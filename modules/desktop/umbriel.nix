# Umbriel Wayland compositor. Config: dotfiles/config/umbriel (auto-linked to
# ~/.config/umbriel), based on upstream's examples/config.toml.
{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    let
      # Upstream forwards touchscreen input only as wl_touch, so fingers do
      # nothing in clients that never bind it (kitty, ...). This falls back to
      # pointer emulation there, like the stylus path already does. Drop it
      # once upstream's src/input/cursor_touch.cpp handles this.
      touchPointerEmulation = pkgs.writeText "umbriel-touch-pointer-emulation.patch" ''
          umbriel: deliver touch as pointer input to clients without wl_touch

          umbriel forwards touchscreen input only through wl_touch. A client that never
          bound wl_touch (kitty and plenty of toolkits) makes wlr_seat_touch_notify_down
          fail ("could not create touch point"), so finger input does nothing there.
          Fall back to a warped cursor + left-button drag for such surfaces, mirroring
          the stylus path's emulation for clients without tablet-v2.
          The cursor shows during the emulated press (a hidden cursor holds no
          pointer focus) and hides again on release when hide_on_touch is set.

          diff --git a/src/input/cursor.h b/src/input/cursor.h
          index a414ce8b..47f75859 100644
          --- a/src/input/cursor.h
          +++ b/src/input/cursor.h
          @@ -584,6 +584,8 @@ namespace umbriel {
               wl_listener m_touchMotion{};
               wl_listener m_touchCancel{};
               wl_listener m_touchFrame{};
          +    // Touch point being delivered as wl_pointer to a surface without wl_touch.
          +    std::optional<int32_t> m_touchEmulatedId;
               wl_listener m_tabletToolAxis{};
               wl_listener m_tabletToolProximity{};
               wl_listener m_tabletToolTip{};
          diff --git a/src/input/cursor_touch.cpp b/src/input/cursor_touch.cpp
          index a9fdb3c6..82051518 100644
          --- a/src/input/cursor_touch.cpp
          +++ b/src/input/cursor_touch.cpp
          @@ -105,6 +105,22 @@ namespace umbriel {
                 }
               }
 
          +    // Clients that never bound wl_touch (kitty, many toolkits) would drop the
          +    // touch on the floor: deliver it as a left-button drag instead, as the
          +    // stylus does for clients without tablet-v2. One emulated finger at a time.
          +    if (surface != nullptr && !m_touchEmulatedId && !wlr_surface_accepts_touch(surface, m_server->seat()->wlr())) {
          +      m_touchEmulatedId = event->touch_id;
          +      const double oldX = m_cursor->x;
          +      const double oldY = m_cursor->y;
          +      wlr_cursor_warp_absolute(m_cursor, &event->touch->base, event->x, event->y);
          +      processMotion(event->time_msec, oldX, oldY);
          +      wlr_seat_pointer_notify_frame(m_server->seat()->wlr());
          +      // The press shows the cursor: a hidden cursor holds no pointer focus, and the drag needs it. Release hides it.
          +      processButton(&m_touchEmulatedId, event->time_msec, BTN_LEFT, WL_POINTER_BUTTON_STATE_PRESSED);
          +      wlr_seat_pointer_notify_frame(m_server->seat()->wlr());
          +      return;
          +    }
          +
               if (surface != nullptr) {
                 // Focus the touched view (click-to-focus equivalent).
                 if (!m_server->sessionLocked() && m_server->exclusiveKeyboardLayer() == nullptr) {
          @@ -123,12 +139,29 @@ namespace umbriel {
             void Cursor::handleTouchUp(void* data) {
               auto* event = static_cast<wlr_touch_up_event*>(data);
               m_server->notifyIdleActivity();
          +    if (m_touchEmulatedId && *m_touchEmulatedId == event->touch_id) {
          +      m_touchEmulatedId.reset();
          +      processButton(&m_touchEmulatedId, event->time_msec, BTN_LEFT, WL_POINTER_BUTTON_STATE_RELEASED);
          +      wlr_seat_pointer_notify_frame(m_server->seat()->wlr());
          +      if (config().input.cursor.hideOnTouch) {
          +        hideCursor();
          +      }
          +      return;
          +    }
               wlr_seat_touch_notify_up(m_server->seat()->wlr(), event->time_msec, event->touch_id);
             }
 
             void Cursor::handleTouchMotion(void* data) {
               auto* event = static_cast<wlr_touch_motion_event*>(data);
               m_server->notifyInputActivity();
          +    if (m_touchEmulatedId && *m_touchEmulatedId == event->touch_id) {
          +      const double oldX = m_cursor->x;
          +      const double oldY = m_cursor->y;
          +      wlr_cursor_warp_absolute(m_cursor, &event->touch->base, event->x, event->y);
          +      processMotion(event->time_msec, oldX, oldY);
          +      wlr_seat_pointer_notify_frame(m_server->seat()->wlr());
          +      return;
          +    }
 
               wlr_seat* seat = m_server->seat()->wlr();
               wlr_touch_point* point = wlr_seat_touch_get_point(seat, event->touch_id);
          @@ -160,6 +193,15 @@ namespace umbriel {
             void Cursor::handleTouchCancel(void* data) {
               auto* event = static_cast<wlr_touch_cancel_event*>(data);
               m_server->notifyIdleActivity();
          +    if (m_touchEmulatedId && *m_touchEmulatedId == event->touch_id) {
          +      m_touchEmulatedId.reset();
          +      processButton(&m_touchEmulatedId, event->time_msec, BTN_LEFT, WL_POINTER_BUTTON_STATE_RELEASED);
          +      wlr_seat_pointer_notify_frame(m_server->seat()->wlr());
          +      if (config().input.cursor.hideOnTouch) {
          +        hideCursor();
          +      }
          +      return;
          +    }
 
               wlr_seat* seat = m_server->seat()->wlr();
               wlr_touch_point* point = wlr_seat_touch_get_point(seat, event->touch_id);
        '';
    in
    {
      imports = [ inputs.umbriel.nixosModules.default ];

      programs.umbriel = {
        enable = true;
        package = inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ touchPointerEmulation ];
        });
      };
    };
}
