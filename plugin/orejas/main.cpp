#define WLR_USE_UNSTABLE

#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/event/EventBus.hpp>

#include "orejas.hpp"

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

static bool hasDeco(const PHLWINDOW& w, const char* name) {
    return std::ranges::any_of(w->presentation().decorations(), [&](const auto& d) { return d->getDisplayName() == name; });
}

static void addTo(const PHLWINDOW& w) {
    if (!hasDeco(w, "Orejas"))
        HyprlandAPI::addWindowDecoration(PHANDLE, w, makeShared<COrejas>(w, COrejas::EARS));
    if (!hasDeco(w, "Costura"))
        HyprlandAPI::addWindowDecoration(PHANDLE, w, makeShared<COrejas>(w, COrejas::STITCH));
}

// focus moved: the old window loses its ears, the new one gets them → repaint both areas
static void damageAll() {
    for (auto& w : Desktop::windowState()->windows()) {
        if (!validMapped(w))
            continue;
        for (auto& d : w->presentation().decorations())
            if (d->getDisplayName() == "Orejas" || d->getDisplayName() == "Costura")
                d->damageEntire();
    }
}

// while an ear is still swinging, keep repainting it
static void onTick() {
    for (auto& w : Desktop::windowState()->windows()) {
        if (!validMapped(w))
            continue;
        for (auto& d : w->presentation().decorations())
            if (d->getDisplayName() == "Orejas")
                if (auto* o = dynamic_cast<COrejas*>(d.get()); o && o->animating())
                    o->damageEntire();
    }
}

// listeners live here (not as function statics) so PLUGIN_EXIT can drop them: a function-static listener survived
// the unload and Hyprland's frame tick then jumped into unmapped code (SIGSEGV in CHyprAnimationManager::frameTick).
static decltype(Event::bus()->m_events.tick.listen([] {})) g_onOpen, g_onActive, g_onTick;

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    if (std::string{__hyprland_api_get_hash()} != std::string{__hyprland_api_get_client_hash()}) {
        HyprlandAPI::addNotification(PHANDLE, "[orejas] built for another Hyprland version, not loading", CHyprColor{1.0, 0.2, 0.2, 1.0}, 6000);
        throw std::runtime_error("[orejas] version mismatch");
    }

    g_onOpen   = Event::bus()->m_events.window.open.listen([](PHLWINDOW w) { addTo(w); });
    g_onActive = Event::bus()->m_events.window.active.listen([](PHLWINDOW, Desktop::eFocusReason) { damageAll(); });
    g_onTick   = Event::bus()->m_events.tick.listen([] { onTick(); });

    for (auto& w : Desktop::windowState()->windows()) {
        if (w->isHidden() || !validMapped(w))
            continue;
        addTo(w);
    }
    return {"orejas", "Gigi's hood ears and stitching on the focused window (gremurin)", "gremurin", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    g_onOpen.reset();
    g_onActive.reset();
    g_onTick.reset();
    g_pHyprRenderer->context().m_pass.removeAllOfType("COrejasPassElement");
}
