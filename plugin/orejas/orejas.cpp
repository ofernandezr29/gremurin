#include "orejas.hpp"

#include <cairo/cairo.h>
#include <cmath>
#include <unordered_map>

#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include <hyprland/src/config/ConfigManager.hpp>
#include <hyprland/src/output/Monitor.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/Renderer.hpp>

using namespace Render;
using namespace Render::GL;

// ---- look: copied from the bar's Hood.qml (logical px) ----------------------------------------------------------
// Hood.qml: band top T = 18; ear(ex, side) = M(ex-24, T+10) Q(ex-14+6s, 0.35T)→(ex+9s, 1.5) Q(ex+14+6s, 0.35T)→(ex+24, T+10)
//           inner ear = (ex-11, T+1) (ex+7s, 8) (ex+11, T+1) in ink·0.8; fill = hoodie orange; outline ink 2; shadow ink +3,+3
static constexpr double T      = 22;   // how far the ear pokes above the border
static constexpr double HALF   = 24;   // half the base width
static constexpr double BELOW  = 5;    // base goes this far under the border top (hidden by the 4px border; windows can be translucent)
static constexpr double SHADOW = 3;
static constexpr double PAD    = 2;
static constexpr double DASH = 6, GAP = 5, STITCH = 1.6;
static constexpr double MIN_W  = 200;  // windows narrower than this get no ears

static const CHyprColor STITCH_COL{0.051, 0.051, 0.063, 0.42}; // ink, translucent

static std::unordered_map<int, SP<Render::ITexture>> g_earTex;  // (scale×100)·2 + side

static SP<Render::ITexture> earTexture(float scale, int side /* -1 left, +1 right */) {
    const int key = (int)std::lround(scale * 100) * 2 + (side > 0 ? 1 : 0);
    if (auto it = g_earTex.find(key); it != g_earTex.end() && it->second && it->second->m_texID)
        return it->second;

    // texture space: ear centre at ex, band-top line at y = T
    const double ex = PAD + HALF + 6, wL = ex + HALF + 6 + SHADOW + PAD, hL = T + BELOW + SHADOW + PAD;
    const int    W = (int)std::ceil(wL * scale), H = (int)std::ceil(hL * scale);
    auto*        surf = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, W, H);
    auto*        cr   = cairo_create(surf);
    cairo_scale(cr, scale, scale);
    cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);

    // cairo has cubic curves only: quadratic (p0, c, p1) → cubic (p0, p0+2/3(c-p0), p1+2/3(c-p1), p1)
    auto quadTo = [&](double x0, double y0, double cx, double cy, double x1, double y1) {
        cairo_curve_to(cr, x0 + 2.0 / 3 * (cx - x0), y0 + 2.0 / 3 * (cy - y0), x1 + 2.0 / 3 * (cx - x1), y1 + 2.0 / 3 * (cy - y1), x1, y1);
    };
    // pointed cat ear, tip leaning outwards (same shape as the bar's Hood.qml)
    auto ear = [&](double dx, double dy, double in) {
        const double s = side;
        const double ax = ex - HALF + in * 1.6 + dx, ay = T + BELOW + dy, tx = ex + 12 * s + dx, ty = 1.5 + in * 1.5 + dy + PAD,
                     bx = ex + HALF - in * 1.6 + dx;
        cairo_new_path(cr);
        cairo_move_to(cr, ax, ay);
        quadTo(ax, ay, ex - 15 + 7 * s + dx, T * 0.45 + in + dy + PAD, tx, ty);
        quadTo(tx, ty, ex + 15 + 7 * s + dx, T * 0.45 + in + dy + PAD, bx, ay);
        cairo_close_path(cr);
    };
    // shadow (ink), fabric (hoodie orange), outline (ink)
    ear(SHADOW, SHADOW, 0);
    cairo_set_source_rgba(cr, 0.051, 0.051, 0.063, 1.0);
    cairo_fill(cr);
    ear(0, 0, 0);
    cairo_set_source_rgba(cr, 0.984, 0.604, 0.173, 1.0); // fb9a2c (hood orange)
    cairo_fill_preserve(cr);
    cairo_set_source_rgba(cr, 0.051, 0.051, 0.063, 1.0);
    cairo_set_line_width(cr, 2.0);
    cairo_stroke(cr);
    // inner ear: the hood's red lining (c8172f), thin ink edge
    ear(0, 2.5, 6);
    cairo_set_source_rgba(cr, 0.784, 0.090, 0.184, 1.0);
    cairo_fill_preserve(cr);
    cairo_set_source_rgba(cr, 0.051, 0.051, 0.063, 0.6);
    cairo_set_line_width(cr, 1.2);
    cairo_stroke(cr);

    cairo_destroy(cr);
    cairo_surface_flush(surf);
    auto tex = g_pHyprRenderer->createTexture(surf);
    cairo_surface_destroy(surf);
    g_earTex[key] = tex;
    return tex;
}
// ---- frame bits (Gigi's hood): X tape patch for the top-right corner, zipper pull for the top-left ----------------
// Both are cairo textures cached per scale. Logical sizes:
static constexpr double ZOOM = 1.35;                  // the bits below are drawn in a 62x40 / 18x30 design box, shown this much bigger
static constexpr double PATCH_W = 62 * ZOOM, PATCH_H = 40 * ZOOM;   // X tape + yellow oval + fang tag
static constexpr double PULL_W = 18 * ZOOM, PULL_H = 30 * ZOOM;     // ring on the border + tab hanging down

static std::unordered_map<int, SP<Render::ITexture>> g_patchTex, g_pullTex;

template <typename F>
static SP<Render::ITexture> cairoTexture(std::unordered_map<int, SP<Render::ITexture>>& cache, float scale, double w, double h, F&& paint) {
    const int key = (int)std::lround(scale * 100);
    if (auto it = cache.find(key); it != cache.end() && it->second && it->second->m_texID)
        return it->second;
    auto* surf = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, (int)std::ceil(w * scale), (int)std::ceil(h * scale));
    auto* cr   = cairo_create(surf);
    cairo_scale(cr, scale * ZOOM, scale * ZOOM);
    cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
    paint(cr);
    cairo_destroy(cr);
    cairo_surface_flush(surf);
    auto tex = g_pHyprRenderer->createTexture(surf);
    cairo_surface_destroy(surf);
    cache[key] = tex;
    return tex;
}

static void ink(cairo_t* cr, double a = 1.0) {
    cairo_set_source_rgba(cr, 0.051, 0.051, 0.063, a);
}

static SP<Render::ITexture> patchTexture(float scale) {
    return cairoTexture(g_patchTex, scale, PATCH_W, PATCH_H, [](cairo_t* cr) {
        // yellow oval patch
        cairo_save(cr);
        cairo_translate(cr, 34, 25);
        cairo_scale(cr, 1.0, 0.48);
        cairo_arc(cr, 0, 0, 15, 0, 2 * M_PI);
        cairo_restore(cr);
        cairo_set_source_rgba(cr, 1.0, 0.812, 0.247, 1.0);
        cairo_fill_preserve(cr);
        ink(cr);
        cairo_set_line_width(cr, 1.4);
        cairo_stroke(cr);
        // black X tape (two strips, little shadow + sheen)
        for (double ang : {0.72, -0.72}) {
            cairo_save(cr);
            cairo_translate(cr, 28, 16);
            cairo_rotate(cr, ang);
            ink(cr, 0.45);
            cairo_rectangle(cr, -15 + 1.6, -4 + 1.6, 30, 8);
            cairo_fill(cr);
            cairo_set_source_rgba(cr, 0.102, 0.102, 0.118, 1.0);
            cairo_rectangle(cr, -15, -4, 30, 8);
            cairo_fill(cr);
            cairo_set_source_rgba(cr, 1, 1, 1, 0.12);
            cairo_rectangle(cr, -15, -4, 30, 2.2);
            cairo_fill(cr);
            cairo_restore(cr);
        }
        // little cream fang tag
        cairo_save(cr);
        cairo_translate(cr, 49, 27);
        cairo_rotate(cr, 0.22);
        ink(cr);
        cairo_rectangle(cr, -8 + 1.6, -7.5 + 1.6, 16, 15);
        cairo_fill(cr);
        cairo_set_source_rgba(cr, 1.0, 0.957, 0.902, 1.0);
        cairo_rectangle(cr, -8, -7.5, 16, 15);
        cairo_fill_preserve(cr);
        ink(cr);
        cairo_set_line_width(cr, 1.2);
        cairo_stroke(cr);
        cairo_move_to(cr, -5, -1.5);
        cairo_curve_to(cr, -3, 1.5, 1, 1.5, 3, -1.5);
        cairo_set_line_width(cr, 1.1);
        cairo_stroke(cr);
        cairo_move_to(cr, -2.4, 0.4);
        cairo_line_to(cr, -1.3, 3.4);
        cairo_line_to(cr, -0.2, 0.9);
        cairo_close_path(cr);
        cairo_set_source_rgba(cr, 1, 1, 1, 1);
        cairo_fill_preserve(cr);
        ink(cr);
        cairo_set_line_width(cr, 0.8);
        cairo_stroke(cr);
        cairo_arc(cr, 4, -3.6, 1.4, 0, 2 * M_PI);
        cairo_set_source_rgba(cr, 0.784, 0.090, 0.184, 1.0);
        cairo_fill(cr);
        cairo_restore(cr);
    });
}

static SP<Render::ITexture> pullTexture(float scale) {
    return cairoTexture(g_pullTex, scale, PULL_W, PULL_H, [](cairo_t* cr) {
        const double cx = 8;
        // tab hanging from the ring (silver, rounded, with a slot), shadow first
        auto tab = [&](double d) {
            const double x = cx - 4.5 + d, y = 7 + d, w = 9, h = 20, r = 4;
            cairo_new_path(cr);
            cairo_arc(cr, x + w - r, y + r, r, -M_PI / 2, 0);
            cairo_arc(cr, x + w - r, y + h - r, r, 0, M_PI / 2);
            cairo_arc(cr, x + r, y + h - r, r, M_PI / 2, M_PI);
            cairo_arc(cr, x + r, y + r, r, M_PI, 3 * M_PI / 2);
            cairo_close_path(cr);
        };
        tab(1.8);
        ink(cr, 0.8);
        cairo_fill(cr);
        tab(0);
        cairo_set_source_rgba(cr, 0.788, 0.800, 0.827, 1.0);
        cairo_fill_preserve(cr);
        ink(cr);
        cairo_set_line_width(cr, 1.3);
        cairo_stroke(cr);
        cairo_move_to(cr, cx, 13);
        cairo_line_to(cr, cx, 22);
        ink(cr, 0.7);
        cairo_set_line_width(cr, 2.2);
        cairo_stroke(cr);
        // ring on the border
        cairo_arc(cr, cx, 5, 3.6, 0, 2 * M_PI);
        cairo_set_source_rgba(cr, 0.788, 0.800, 0.827, 1.0);
        cairo_set_line_width(cr, 2.4);
        cairo_stroke_preserve(cr);
        ink(cr);
        cairo_set_line_width(cr, 0.8);
        cairo_stroke(cr);
    });
}

// where the ear centre (ex) sits inside its texture
static constexpr double EX_IN_TEX = PAD + HALF + 6;

// ---- wobble -------------------------------------------------------------------------------------------------------
// each ear is a damped spring (angle in radians); moving the window pushes it: sideways → both ears lean against the
// movement, up/down → they flap open/closed. Numbers tuned so a normal drag gives ~10–15°.
static constexpr double K     = 170;   // stiffness  (~2 Hz)
static constexpr double DAMP  = 7.5;   // damping
static constexpr double PUSHX = 0.06;  // rad/s added per px moved sideways
static constexpr double PUSHY = 0.035; // ... per px moved vertically (opposite for each ear)
static constexpr double MAXA  = 0.5;

bool COrejas::animating() const {
    return m_part == EARS && (std::abs(m_ang[0]) + std::abs(m_ang[1]) > 0.002 || std::abs(m_angV[0]) + std::abs(m_angV[1]) > 0.02);
}

void COrejas::stepWobble(const Vector2D& pos) {
    const auto now = std::chrono::steady_clock::now();
    double     dt  = std::chrono::duration<double>(now - m_lastT).count();
    m_lastT        = now;
    if (!m_havePos || dt > 0.25) {     // first frame / we weren't drawn for a while (focus came back): no kick
        m_havePos = true;
        m_lastPos = pos;
        m_ang[0] = m_ang[1] = m_angV[0] = m_angV[1] = 0;
        return;
    }
    dt              = std::clamp(dt, 0.001, 0.05);
    const Vector2D d = pos - m_lastPos;
    m_lastPos       = pos;
    for (int i = 0; i < 2; ++i) {
        const double side = i == 0 ? -1 : 1;
        // jumps (workspace change, snapping) would be a slap: cap the kick
        m_angV[i] += std::clamp(d.x * PUSHX + side * d.y * PUSHY, -6.0, 6.0) * (i == 0 ? 1.0 : 0.92);
        m_angV[i] += (-K * m_ang[i] - DAMP * m_angV[i]) * dt;
        m_ang[i] = std::clamp(m_ang[i] + m_angV[i] * dt, -MAXA, MAXA);
    }
}

// ---- decoration -------------------------------------------------------------------------------------------------
COrejas::COrejas(PHLWINDOW w, ePart part) : IHyprWindowDecoration(w), m_window(w), m_part(part) {}

COrejas::~COrejas() {
    damageEntire();
}

SDecorationPositioningInfo COrejas::getPositioningInfo() {
    // absolute like the shadow: no layout space, but the extents cover the ears so moving the window damages them
    SDecorationPositioningInfo info;
    info.policy         = DECORATION_POSITION_ABSOLUTE;
    info.reserved       = false;
    info.edges          = DECORATION_EDGE_TOP;
    info.desiredExtents = m_part == EARS ? SBoxExtents{.topLeft = Vector2D(0.0, T + PAD + 2.0), .bottomRight = Vector2D(SHADOW, 0.0)} : SBoxExtents{};
    return info;
}

void COrejas::onPositioningReply(const SDecorationPositioningReply&) {}

uint64_t COrejas::getDecorationFlags() {
    return DECORATION_NON_SOLID;
}

eDecorationLayer COrejas::getDecorationLayer() {
    // ears behind the window and its border (their base is hidden, like behind the bar's band); stitch on top
    return m_part == EARS ? DECORATION_LAYER_BOTTOM : DECORATION_LAYER_OVER;
}

eDecorationType COrejas::getDecorationType() {
    return DECORATION_CUSTOM;
}

std::string COrejas::getDisplayName() {
    return m_part == EARS ? "Orejas" : "Costura";
}

void COrejas::updateWindow(PHLWINDOW) {
    damageEntire();
}

void COrejas::damageEntire() {
    const auto W = m_window.lock();
    if (!W)
        return;
    static auto  PBORDER = CConfigValue<Config::INTEGER>("general:border_size");
    const auto   pos     = W->position(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
    const auto   size    = W->size(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
    const double B       = *PBORDER;
    CBox         box{pos.x - B - 2, pos.y - B - T - PAD - 4, size.x + 2 * B + SHADOW + 4, size.y + 2 * B + T + PAD + 6};
    box.translate(m_presentation.workspaceOffset + m_presentation.floatingOffset);
    g_pHyprRenderer->damageBox(box);
    if (!m_lastDamage.empty())
        g_pHyprRenderer->damageBox(m_lastDamage);
    m_lastDamage = box;
}

void COrejas::draw(Render::CRenderContext& ctx, PHLMONITOR, float const& a, const Render::SWindowRenderPresentation& presentation) {
    if (!validMapped(m_window))
        return;
    const auto W = m_window.lock();
    if (!W->m_ruleApplicator->decorate().valueOrDefault())
        return;
    if (W != Desktop::focusState()->window())
        return;
    m_presentation = presentation;
    g_pHyprRenderer->addPassElement(ctx, makeUnique<COrejasPassElement>(COrejasPassElement::SData{.deco = this, .a = a}));
}

void COrejas::drawPass(Render::CRenderContext& ctx, PHLMONITOR pMonitor, float a) {
    const auto W = m_window.lock();
    if (!W || !pMonitor)
        return;

    static auto  PBORDER = CConfigValue<Config::INTEGER>("general:border_size");
    const double B       = *PBORDER;

    auto pos  = W->position(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
    auto size = W->size(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
    pos       = pos + m_presentation.workspaceOffset + m_presentation.floatingOffset - pMonitor->m_position;

    // fullscreen (window covers the monitor) → nothing
    // (size is logical, m_size is in pixels: compare against the logical size or a 1.5x screen never matches)
    const auto logical = pMonitor->m_size / pMonitor->m_scale;
    if (size.x >= logical.x - 1 && size.y >= logical.y - 1)
        return;
    if (size.x < 40 || size.y < 40)
        return;

    g_pHyprOpenGL->scissor(ctx, nullptr);

    const double R  = W->presentation().rounding() + B;
    const double ox = pos.x - B, oy = pos.y - B, ow = size.x + 2 * B, oh = size.y + 2 * B;
    if (m_part == EARS)
        drawEars(ctx, pMonitor, a, ox, oy, ow, R);
    else
        drawStitch(ctx, pMonitor, a, ox, oy, ow, oh, R, B);
}

void COrejas::drawStitch(Render::CRenderContext& ctx, PHLMONITOR pMonitor, float a, double ox, double oy, double ow, double oh, double R, double B) {
    if (B < 3)
        return;
    const float  S   = pMonitor->m_scale;
    const double mid = B / 2.0;
    auto dashes = [&](double x0, double y0, double len, bool horizontal) {
        for (double t = 0; t + DASH <= len; t += DASH + GAP) {
            CBox r = horizontal ? CBox{x0 + t, y0 - STITCH / 2, DASH, STITCH} : CBox{x0 - STITCH / 2, y0 + t, STITCH, DASH};
            r.scale(S).round();
            if (r.w < 1)
                r.w = 1;
            if (r.h < 1)
                r.h = 1;
            g_pHyprOpenGL->renderRect(ctx, r, CHyprColor{STITCH_COL.r, STITCH_COL.g, STITCH_COL.b, STITCH_COL.a * a}, {});
        }
    };
    const double hx = ox + R, hlen = ow - 2 * R, vy = oy + R, vlen = oh - 2 * R;
    if (hlen > DASH) {
        // top edge = the hood's zipper: dark tape across the border, silver teeth alternating up/down
        CBox tape{hx, oy, hlen, B};
        tape.scale(S).round();
        g_pHyprOpenGL->renderRect(ctx, tape, CHyprColor{0.165, 0.169, 0.192, a}, {});
        int i = 0;
        for (double t = 1; t + 2.4 <= hlen; t += 3.4, ++i) {
            CBox tooth{hx + t, oy + (i % 2 ? 0.4 : B - 2.4 - 0.4), 2.4, 2.4};
            tooth.scale(S).round();
            if (tooth.w < 1)
                tooth.w = 1;
            if (tooth.h < 1)
                tooth.h = 1;
            g_pHyprOpenGL->renderRect(ctx, tooth, CHyprColor{0.788, 0.800, 0.827, a}, {});
        }
        dashes(hx, oy + oh - mid, hlen, true);
    }
    if (vlen > DASH) {
        dashes(ox + mid, vy, vlen, false);
        dashes(ox + ow - mid, vy, vlen, false);
    }
    if (ow < MIN_W || oh < 80)
        return;
    // X tape patch stuck over the top-left corner, zipper pull hanging off the right end of the zipper
    if (auto pull = pullTexture(S); pull && pull->m_texID) {
        CBox b{ox + ow - R - 8 - PULL_W, oy + B / 2 - 5 * ZOOM, PULL_W, PULL_H};
        b.scale(S).round();
        g_pHyprOpenGL->renderTexture(ctx, pull, b, {.a = a});
    }
    if (auto patch = patchTexture(S); patch && patch->m_texID) {
        CBox b{ox - 20, oy - 24, PATCH_W, PATCH_H};
        b.scale(S).round();
        g_pHyprOpenGL->renderTexture(ctx, patch, b, {.a = a});
    }
}

void COrejas::drawEars(Render::CRenderContext& ctx, PHLMONITOR pMonitor, float a, double ox, double oy, double ow, double R) {
    if (ow < MIN_W)
        return;
    if (const auto W = m_window.lock())
        stepWobble(W->position(Desktop::View::IGeometric::GEOMETRIC_CURRENT));
    const float S = pMonitor->m_scale;
    // ear centres: in from each side, like the hood's ears sit over its corners
    const double inset = std::max(R + HALF + 2, ow * 0.14);
    for (int side : {-1, 1}) {
        const int i = side < 0 ? 0 : 1;
        auto tex = earTexture(S, side);
        if (!tex || !tex->m_texID)
            continue;
        const double ex = side < 0 ? ox + inset : ox + ow - inset;
        CBox         b{ex - EX_IN_TEX, oy - T - PAD, tex->m_size.x / S, tex->m_size.y / S};
        b.scale(S).round();
        b.rot = m_ang[i];
        g_pHyprOpenGL->renderTexture(ctx, tex, b, {.a = a});
    }
}

std::vector<UP<IPassElement>> COrejasPassElement::draw(Render::CRenderContext& ctx) {
    m_data.deco->drawPass(ctx, ctx.m_data.pMonitor.lock(), m_data.a);
    return {};
}
