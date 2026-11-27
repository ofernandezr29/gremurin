#pragma once
// orejas — gremurin's Hyprland plugin: the focused window wears Gigi's hood.
// Two cat ears (the same ones as the bar's hood) poke up from behind its top edge, and a dashed stitch runs
// along its border. Two decorations per window: the ears go UNDER (so the border hides their base, like the
// bar's band does) and the stitch goes OVER the border.

#define WLR_USE_UNSTABLE

#include <hyprland/src/render/decorations/IHyprWindowDecoration.hpp>
#include <hyprland/src/render/pass/PassElement.hpp>
#include <hyprland/src/render/WindowRenderPresentation.hpp>
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <chrono>

inline HANDLE PHANDLE = nullptr;

class COrejas : public IHyprWindowDecoration {
  public:
    enum ePart : uint8_t { EARS, STITCH };
    COrejas(PHLWINDOW, ePart);
    ~COrejas() override;

    SDecorationPositioningInfo getPositioningInfo() override;
    void                       onPositioningReply(const SDecorationPositioningReply& reply) override;
    void                       draw(Render::CRenderContext& ctx, PHLMONITOR pMonitor, float const& a, const Render::SWindowRenderPresentation& presentation) override;
    eDecorationType            getDecorationType() override;
    void                       updateWindow(PHLWINDOW) override;
    void                       damageEntire() override;
    uint64_t                   getDecorationFlags() override;
    eDecorationLayer           getDecorationLayer() override;
    std::string                getDisplayName() override;

    void                       drawPass(Render::CRenderContext& ctx, PHLMONITOR pMonitor, float a);
    void                       drawEars(Render::CRenderContext& ctx, PHLMONITOR pMonitor, float a, double ox, double oy, double ow, double R);
    void                       drawStitch(Render::CRenderContext& ctx, PHLMONITOR pMonitor, float a, double ox, double oy, double ow, double oh, double R, double B);

  private:
    PHLWINDOWREF                       m_window;
    ePart                              m_part;

    // ear wobble: a damped spring per ear, kicked by how the window moves
  public:
    bool                               animating() const;
  private:
    void                               stepWobble(const Vector2D& pos);
    Vector2D                           m_lastPos;
    bool                               m_havePos = false;
    std::chrono::steady_clock::time_point m_lastT;
    double                             m_ang[2]  = {0, 0};
    double                             m_angV[2] = {0, 0};
    Render::SWindowRenderPresentation  m_presentation;
    CBox                               m_lastDamage;
};

class COrejasPassElement : public IPassElement {
  public:
    struct SData {
        COrejas* deco = nullptr;
        float    a    = 1.F;
    };
    explicit COrejasPassElement(const SData& d) : m_data(d) {}
    ~COrejasPassElement() override = default;

    std::vector<UP<IPassElement>> draw(Render::CRenderContext& ctx) override;
    bool                          needsLiveBlur(Render::CRenderContext&) override { return false; }
    bool                          needsPrecomputeBlur(Render::CRenderContext&) override { return false; }
    const char*                   passName() override { return "COrejasPassElement"; }
    ePassElementType              type() override { return EK_CUSTOM; }

  private:
    SData m_data;
};
