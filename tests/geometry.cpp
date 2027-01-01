#include "../src/hd_geometry.h"

using hd::Size;
constexpr Size low{800, 600}, high{3840, 2160};

static_assert(hd::supported(low, low, high, true));
static_assert(hd::supported(high, low, high, true));
static_assert(hd::supported({1366, 768}, low, high, true));
static_assert(!hd::supported({1365, 768}, low, high, true));
static_assert(!hd::supported({1366, 767}, low, high, true));
static_assert(hd::supported({1365, 767}, low, high, false));
static_assert(!hd::supported({798, 600}, low, high, true));
static_assert(!hd::supported({800, 598}, low, high, true));
static_assert(!hd::supported({3842, 2160}, low, high, true));
static_assert(!hd::supported({3840, 2162}, low, high, true));
static_assert(!hd::supported(low, high, low, true));
static_assert(!hd::supported(low, {0, 0}, high, true));

constexpr bool placed(Size screen, Size canvas, int x, int y) {
    hd::Point pos{-1, -1};
    return hd::center(screen, canvas, pos) && pos.x == x && pos.y == y;
}

static_assert(placed({1920, 1080}, {640, 480}, 640, 300));
static_assert(placed(high, {640, 480}, 1600, 840));
static_assert(placed({1920, 1080}, {1024, 768}, 448, 156));
static_assert(placed(high, {1280, 1024}, 1280, 568));
static_assert(placed({1366, 768}, {1023, 765}, 171, 1));
static_assert(placed(low, low, 0, 0));
static_assert(placed({2147483647, 2147483647}, {1, 1}, 1073741823, 1073741823));

constexpr bool rejected(Size canvas) {
    hd::Point pos{12, 34};
    return !hd::center(low, canvas, pos) && pos.x == 12 && pos.y == 34;
}

static_assert(rejected({801, 600}));
static_assert(rejected({800, 601}));
static_assert(rejected({-1, 10}));
static_assert(rejected({10, 0}));
