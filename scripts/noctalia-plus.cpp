// noctalia-plus: build and activate a Noctalia-colored variant of Gruvbox-Plus-Dark.
//
// Build: g++ -std=c++20 -O2 -pthread noctalia-plus.cpp -o noctalia-plus
// Usage: noctalia-plus [--palette FILE] [--clear-cache] [--no-apply]

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fcntl.h>
#include <filesystem>
#include <fstream>
#include <map>
#include <numbers>
#include <set>
#include <sstream>
#include <string>
#include <sys/file.h>
#include <sys/wait.h>
#include <thread>
#include <unistd.h>
#include <unordered_map>
#include <vector>

namespace fs = std::filesystem;

namespace {

const std::string BASE_THEME = "Gruvbox-Plus-Dark";
const std::string LINK_PREFIX = "Noctalia-Plus";
const std::string DISPLAY_NAME = "Noctalia Plus";
constexpr size_t CACHE_KEEP = 3;

[[noreturn]] void die(const std::string& message) {
  std::fprintf(stderr, "noctalia-plus: error: %s\n", message.c_str());
  std::exit(1);
}

std::string env_or(const char* name, const std::string& fallback) {
  const char* value = std::getenv(name);
  return value && *value ? value : fallback;
}

std::string read_file(const fs::path& path) {
  std::ifstream in(path, std::ios::binary);
  if (!in) die("cannot read " + path.string());
  std::ostringstream out;
  out << in.rdbuf();
  return out.str();
}

void write_file(const fs::path& path, const std::string& data) {
  std::ofstream out(path, std::ios::binary | std::ios::trunc);
  out << data;
  out.close();
  if (!out) die("cannot write " + path.string());
}

// ---------------------------------------------------------------- color math

struct Lab { double L, a, b; };

double to_linear(double c) {
  return c <= 0.04045 ? c / 12.92 : std::pow((c + 0.055) / 1.055, 2.4);
}

double to_srgb(double c) {
  return c <= 0.0031308 ? c * 12.92 : 1.055 * std::pow(c, 1 / 2.4) - 0.055;
}

Lab to_oklab(uint32_t rgb) {
  double r = to_linear((rgb >> 16 & 255) / 255.0);
  double g = to_linear((rgb >> 8 & 255) / 255.0);
  double b = to_linear((rgb & 255) / 255.0);
  double l = std::cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  double m = std::cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  double s = std::cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return {
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
  };
}

// Converts to sRGB, reducing chroma until the color fits in the gamut.
uint32_t from_oklab(Lab c) {
  double rgb[3];
  for (int step = 0; step < 24; ++step) {
    double l = std::pow(c.L + 0.3963377774 * c.a + 0.2158037573 * c.b, 3);
    double m = std::pow(c.L - 0.1055613458 * c.a - 0.0638541728 * c.b, 3);
    double s = std::pow(c.L - 0.0894841775 * c.a - 1.2914855480 * c.b, 3);
    rgb[0] = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s;
    rgb[1] = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s;
    rgb[2] = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s;
    if (std::ranges::all_of(rgb, [](double v) { return v >= -0.001 && v <= 1.001; })) break;
    c.a *= 0.9;
    c.b *= 0.9;
  }
  uint32_t out = 0;
  for (double v : rgb) out = out << 8 | uint32_t(std::lround(to_srgb(std::clamp(v, 0.0, 1.0)) * 255));
  return out;
}

// CIE L*, the same scale as Material "tone".
double tone_of(uint32_t rgb) {
  double y = 0.2126 * to_linear((rgb >> 16 & 255) / 255.0)
    + 0.7152 * to_linear((rgb >> 8 & 255) / 255.0)
    + 0.0722 * to_linear((rgb & 255) / 255.0);
  return y > 0.008856 ? 116 * std::cbrt(y) - 16 : 903.3 * y;
}

double chroma(const Lab& c) { return std::hypot(c.a, c.b); }

double hue(const Lab& c) {
  double degrees = std::atan2(c.b, c.a) * 180 / std::numbers::pi;
  return degrees < 0 ? degrees + 360 : degrees;
}

Lab from_lch(double L, double C, double h) {
  double radians = h * std::numbers::pi / 180;
  return {L, C * std::cos(radians), C * std::sin(radians)};
}

Lab mix(const Lab& x, const Lab& y, double t) {
  return {std::lerp(x.L, y.L, t), std::lerp(x.a, y.a, t), std::lerp(x.b, y.b, t)};
}

// ---------------------------------------------------------------- recoloring

class Recolorer {
 public:
  explicit Recolorer(const std::string& palette_text) {
    std::map<std::string, uint32_t> palette;
    std::istringstream in(palette_text);
    std::string key, value;
    while (in >> key >> value) {
      if (value.size() != 7 || value[0] != '#') die("bad color for " + key);
      palette[key] = std::stoul(value.substr(1), nullptr, 16);
    }
    auto get = [&](const std::string& name) {
      auto it = palette.find(name);
      if (it == palette.end()) die("palette is missing " + name);
      return it->second;
    };

    for (int i = 0; i <= 10; ++i) neutrals_[i] = to_oklab(get("neutral." + std::to_string(i * 10)));
    primary_ = to_oklab(get("primary"));

    // Gruvbox neutral ramp, used to recognize neutrals (creams are quite chromatic).
    for (uint32_t rgb : {0x000000, 0x1d2021, 0x282828, 0x32302f, 0x3c3836, 0x504945, 0x665c54,
                         0x7c6f64, 0x928374, 0xa89984, 0xbdae93, 0xd5c4a1, 0xebdbb2, 0xfbf1c7}) {
      ramp_.push_back(to_oklab(rgb));
    }

    // Hue anchors: how far the theme moves each Gruvbox hue, and its relative chroma.
    const std::pair<const char*, uint32_t> anchors[] = {
      {"red", 0xcc241d}, {"yellow", 0xd79921}, {"green", 0x98971a},
      {"cyan", 0x689d6a}, {"blue", 0x458588}, {"magenta", 0xb16286}
    };
    for (auto [name, reference] : anchors) {
      Lab ref = to_oklab(reference);
      Lab theme = mix(to_oklab(get(std::string("dark.") + name)),
                      to_oklab(get(std::string("light.") + name)), 0.5);
      double shift = std::remainder(hue(theme) - hue(ref), 360.0);
      anchors_.push_back({
        hue(ref),
        std::clamp(shift, -20.0, 20.0),
        std::clamp(chroma(theme) / chroma(ref), 0.6, 1.4)
      });
    }
    std::ranges::sort(anchors_, {}, &Anchor::hue);
  }

  uint32_t map(uint32_t rgb, bool folder) const {
    Lab src = to_oklab(rgb);
    if (folder && (rgb == 0x83a598 || rgb == 0x458588 || rgb == 0x076678)) {
      return from_oklab(from_lch(src.L, chroma(primary_), hue(primary_)));
    }
    if (is_neutral(src)) {
      double position = std::clamp(tone_of(rgb) / 10, 0.0, 10.0);
      int low = std::min(int(position), 9);
      return from_oklab(mix(neutrals_[low], neutrals_[low + 1], position - low));
    }
    double h = hue(src);
    size_t next = 0;
    while (next < anchors_.size() && anchors_[next].hue <= h) ++next;
    const Anchor& a = anchors_[(next + anchors_.size() - 1) % anchors_.size()];
    const Anchor& b = anchors_[next % anchors_.size()];
    double span = std::fmod(b.hue - a.hue + 360, 360);
    double t = std::fmod(h - a.hue + 360, 360) / span;
    return from_oklab(from_lch(src.L,
                               chroma(src) * std::lerp(a.ratio, b.ratio, t),
                               h + std::lerp(a.shift, b.shift, t)));
  }

 private:
  struct Anchor { double hue, shift, ratio; };

  bool is_neutral(const Lab& c) const {
    if (chroma(c) < 0.02) return true;
    size_t i = 1;
    while (i + 1 < ramp_.size() && ramp_[i].L < c.L) ++i;
    double t = std::clamp((c.L - ramp_[i - 1].L) / (ramp_[i].L - ramp_[i - 1].L), 0.0, 1.0);
    Lab on_ramp = mix(ramp_[i - 1], ramp_[i], t);
    return std::hypot(c.a - on_ramp.a, c.b - on_ramp.b) < 0.022;
  }

  Lab neutrals_[11];
  Lab primary_;
  std::vector<Lab> ramp_;
  std::vector<Anchor> anchors_;
};

int hex_digit(char c) {
  if (c >= '0' && c <= '9') return c - '0';
  c |= 32;
  return c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
}

// Rewrites #rgb and #rrggbb color values, leaving url(#id) and href="#id" alone.
std::string recolor(const std::string& svg, const Recolorer& recolorer, bool folder,
                    std::unordered_map<uint64_t, std::string>& memo) {
  std::string out;
  out.reserve(svg.size());
  size_t copied = 0;
  for (size_t pos = svg.find('#'); pos != std::string::npos; pos = svg.find('#', pos + 1)) {
    size_t before = pos;
    while (before > 0 && svg[before - 1] == ' ') --before;
    if (before == 0 || !std::strchr(":\"'", svg[before - 1])) continue;
    if (before >= 6 && svg.compare(before - 6, 5, "href=") == 0) continue;

    uint32_t rgb = 0;
    size_t length = 0;
    while (pos + 1 + length < svg.size() && length < 7) {
      int digit = hex_digit(svg[pos + 1 + length]);
      if (digit < 0) break;
      rgb = rgb << 4 | digit;
      ++length;
    }
    if (length != 3 && length != 6) continue;
    char after = pos + 1 + length < svg.size() ? svg[pos + 1 + length] : ';';
    if (std::isalnum(static_cast<unsigned char>(after)) || after == '-' || after == '_') continue;
    if (length == 3) rgb = (rgb >> 8) * 0x110000 + (rgb >> 4 & 15) * 0x1100 + (rgb & 15) * 0x11;

    auto [it, inserted] = memo.try_emplace(uint64_t(rgb) << 1 | folder);
    if (inserted) {
      char hex[8];
      std::snprintf(hex, sizeof hex, "#%06x", recolorer.map(rgb, folder));
      it->second = hex;
    }
    out.append(svg, copied, pos - copied).append(it->second);
    copied = pos + 1 + length;
  }
  out.append(svg, copied, std::string::npos);
  return out;
}

// A folder icon that should follow the primary color (not an explicit color variant).
// "plasma" is the pack's default look (folder.svg links to it), so it is not listed.
bool is_primary_folder(const fs::path& relative) {
  static const std::set<std::string> colors = {
    "black", "blue", "caramel", "citron", "firebrick", "gold", "green", "grey", "highland",
    "jade", "lavender", "lime", "olive", "orange", "pistachio", "pumpkin", "purple",
    "red", "rust", "sapphire", "tomato", "violet", "white", "yellow"
  };
  const std::string top = relative.begin()->string();
  if (top != "places" && top != "status" && top != "mimetypes") return false;
  std::string stem = relative.stem().string();
  if (const size_t at = stem.find("-plasma"); at != std::string::npos) stem.erase(at, 7);
  bool folder = false;
  for (const char* prefix : {"folder", "default-folder", "user-home", "user-desktop",
                             "default-user-", "inode-directory"}) {
    folder |= stem.starts_with(prefix);
  }
  if (!folder) return false;
  std::istringstream tokens(stem);
  for (std::string token; std::getline(tokens, token, '-');) {
    if (colors.contains(token)) return false;
  }
  return true;
}

// ---------------------------------------------------------------- build

void build_theme(const fs::path& source, const fs::path& out, const Recolorer& recolorer) {
  std::vector<fs::path> files;
  std::vector<std::pair<fs::path, fs::path>> links;

  fs::create_directories(out);
  for (auto it = fs::recursive_directory_iterator(source); it != fs::end(it); ++it) {
    const fs::path relative = it->path().lexically_relative(source);
    // Symbolic icons are recolored by toolkits and are inherited from the base theme.
    if (relative.filename() == "symbolic") {
      it.disable_recursion_pending();
      continue;
    }
    if (it->is_symlink()) {
      if (relative.extension() == ".svg" || it->is_directory()) {
        links.emplace_back(relative, fs::read_symlink(it->path()));
      }
    } else if (it->is_directory()) {
      fs::create_directory(out / relative);
    } else if (relative.extension() == ".svg") {
      files.push_back(relative);
    }
  }

  std::atomic<size_t> next = 0;
  {
    std::vector<std::jthread> workers;
    for (unsigned i = std::max(1u, std::min(8u, std::thread::hardware_concurrency())); i > 0; --i) {
      workers.emplace_back([&] {
        std::unordered_map<uint64_t, std::string> memo;
        for (size_t n; (n = next++) < files.size();) {
          const fs::path& relative = files[n];
          write_file(out / relative, recolor(read_file(source / relative), recolorer,
                                             is_primary_folder(relative), memo));
        }
      });
    }
  }
  for (const auto& [relative, target] : links) fs::create_symlink(target, out / relative);

  std::istringstream in(read_file(source / "index.theme"));
  std::string index, line;
  while (std::getline(in, line)) {
    if (line.starts_with("Name=")) line = "Name=" + DISPLAY_NAME;
    else if (line.starts_with("Comment=")) line = "Comment=Gruvbox Plus recolored by Noctalia";
    else if (line.starts_with("Inherits=")) line.insert(9, BASE_THEME + ",");
    index += line + "\n";
  }
  write_file(out / "index.theme", index);
}

// ---------------------------------------------------------------- publish

void replace_link(const fs::path& target, const fs::path& link) {
  const fs::path temporary = link.string() + ".tmp";
  fs::remove(temporary);
  fs::create_directory_symlink(target, temporary);
  fs::rename(temporary, link);
}

void run(std::vector<const char*> args) {
  args.push_back(nullptr);
  pid_t pid = fork();
  if (pid == 0) {
    execvp(args[0], const_cast<char* const*>(args.data()));
    _exit(127);
  }
  int status = 0;
  if (pid < 0 || waitpid(pid, &status, 0) < 0 || status != 0) {
    std::fprintf(stderr, "noctalia-plus: warning: %s failed\n", args[0]);
  }
}

// Replaces the line starting with `key` (or adds it after `section`) and saves atomically.
void set_line(const fs::path& path, const std::string& key, const std::string& replacement,
              const std::string& section) {
  std::istringstream in(fs::exists(path) ? read_file(path) : section);
  std::string out, line;
  bool found = false;
  while (std::getline(in, line)) {
    if (line.starts_with(key)) {
      line = replacement;
      found = true;
    }
    out += line + "\n";
  }
  if (!found) {
    size_t at = section.empty() ? std::string::npos : out.find(section);
    out.insert(at == std::string::npos ? out.size() : at + section.size() + 1, replacement + "\n");
  }
  const fs::path real = fs::exists(path) ? fs::canonical(path) : path;
  fs::create_directories(real.parent_path());
  write_file(real.string() + ".tmp", out);
  fs::rename(real.string() + ".tmp", real);
}

// Order matters: GSettings first, then the settings.ini write that wakes Noctalia and Luciole.
void activate(const std::string& name, const fs::path& config) {
  run({"gsettings", "set", "org.gnome.desktop.interface", "icon-theme", name.c_str()});
  if (fs::exists(config / "xsettingsd/xsettingsd.conf")) {
    set_line(config / "xsettingsd/xsettingsd.conf", "Net/IconThemeName ",
             "Net/IconThemeName \"" + name + "\"", "");
  }
  for (const char* file : {"gtk-4.0/settings.ini", "gtk-3.0/settings.ini"}) {
    set_line(config / file, "gtk-icon-theme-name", "gtk-icon-theme-name=" + name, "[Settings]");
  }
}

// Keeps only the current link.
void prune_links(const fs::path& icons, const std::string& current) {
  std::vector<fs::path> stale;
  for (const auto& entry : fs::directory_iterator(icons)) {
    const std::string name = entry.path().filename().string();
    if (entry.is_symlink() && name.starts_with(LINK_PREFIX) && name != current) {
      stale.push_back(entry.path());
    }
  }
  for (const auto& path : stale) fs::remove(path);
}

void prune_cache(const fs::path& cache, const std::set<std::string>& keep) {
  std::vector<std::pair<fs::file_time_type, fs::path>> builds;
  for (const auto& entry : fs::directory_iterator(cache)) {
    if (entry.is_directory()) builds.emplace_back(entry.last_write_time(), entry.path());
  }
  std::ranges::sort(builds, std::greater{});
  for (size_t i = CACHE_KEEP; i < builds.size(); ++i) {
    if (!keep.contains(builds[i].second.filename().string())) fs::remove_all(builds[i].second);
  }
}

std::string hash_hex(const std::string& data) {
  uint64_t hash = 14695981039346656037ull;
  for (unsigned char c : data) hash = (hash ^ c) * 1099511628211ull;
  char out[17];
  std::snprintf(out, sizeof out, "%016llx", static_cast<unsigned long long>(hash));
  return std::string(out, 12);
}

}  // namespace

int main(int argc, char** argv) {
  const std::string home = env_or("HOME", "");
  if (home.empty()) die("HOME is not set");
  const fs::path cache_home = env_or("XDG_CACHE_HOME", home + "/.cache");
  const fs::path config = env_or("XDG_CONFIG_HOME", home + "/.config");
  const fs::path icons = fs::path(env_or("XDG_DATA_HOME", home + "/.local/share")) / "icons";
  const fs::path cache = cache_home / "noctalia-plus";
  fs::path palette = cache_home / "noctalia/noctalia-plus.palette";
  bool clear = false, apply = true;

  for (int i = 1; i < argc; ++i) {
    const std::string arg = argv[i];
    if (arg == "--palette" && i + 1 < argc) palette = argv[++i];
    else if (arg == "--clear-cache") clear = true;
    else if (arg == "--no-apply") apply = false;
    else die("usage: noctalia-plus [--palette FILE] [--clear-cache] [--no-apply]");
  }

  try {
    fs::create_directories(cache);
    const int lock = open((cache / ".lock").c_str(), O_CREAT | O_RDWR | O_CLOEXEC, 0600);
    if (lock < 0 || flock(lock, LOCK_EX) != 0) die("cannot lock the cache");

    if (clear) {
      for (const auto& entry : fs::directory_iterator(cache)) {
        if (entry.is_directory()) fs::remove_all(entry.path());
      }
      // Nothing to rebuild from until Noctalia has rendered the template once.
      if (!fs::exists(palette)) return 0;
    }

    const fs::path source = icons / BASE_THEME;
    // Read under the lock: when hooks pile up, the latest palette wins.
    const std::string palette_text = read_file(palette);
    const auto source_time = fs::last_write_time(source / "index.theme").time_since_epoch().count();
    const std::string key = hash_hex(palette_text + source.string() + std::to_string(source_time)
                                     + __DATE__ __TIME__);
    const fs::path build = cache / key;

    if (!fs::exists(build)) {
      const fs::path temporary = cache / (key + ".tmp");
      fs::remove_all(temporary);
      build_theme(source, temporary, Recolorer(palette_text));
      fs::rename(temporary, build);
      std::printf("noctalia-plus: built %s\n", key.c_str());
    } else {
      std::printf("noctalia-plus: cache hit %s\n", key.c_str());
    }
    fs::last_write_time(build, fs::file_time_type::clock::now());

    if (!apply) return 0;

    // A new name per palette defeats every name-keyed and path-keyed icon cache.
    const std::string name = LINK_PREFIX + "-" + key;
    std::string previous;
    const fs::path state = cache / ".current";
    if (fs::exists(state)) previous = read_file(state);
    fs::create_directories(icons);
    replace_link(build, icons / name);
    activate(name, config);
    if (previous != name) write_file(state, name);
    else previous.clear();
    prune_links(icons, name);

    std::set<std::string> keep = {key};
    if (previous.starts_with(LINK_PREFIX + "-")) keep.insert(previous.substr(LINK_PREFIX.size() + 1));
    prune_cache(cache, keep);
  } catch (const std::exception& error) {
    die(error.what());
  }
}
