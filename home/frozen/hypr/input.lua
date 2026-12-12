----------------------------------------------------------------------
-- Input: keyboard layouts, click to focus, never warp the cursor
----------------------------------------------------------------------
hl.config({
    input = {
        follow_mouse = 2,
        float_switch_override_focus = 0,

        -- The layouts are listed in home/frozen/settings.nix (keyboardLayouts)
        kb_layout  = settings.kb_layout,
        kb_variant = settings.kb_variant,

        -- Right Ctrl = Compose
        -- Layout switching is handled by the Super+' binding in binds.lua
        kb_options = "compose:rctrl",

        -- Pointer speed and wheel speed: `pointer` in home/frozen/settings.nix
        sensitivity   = settings.pointer_sensitivity,
        accel_profile = settings.pointer_accel,
        scroll_factor = settings.scroll_factor,

        -- Touchpad: `pointer.touchpad` in home/frozen/settings.nix
        touchpad = {
            natural_scroll       = settings.touchpad_natural_scroll,
            tap_to_click         = settings.touchpad_tap,
            disable_while_typing = settings.touchpad_typing,
            clickfinger_behavior = settings.touchpad_clickfinger,
            drag_lock            = settings.touchpad_drag_lock,
            scroll_factor        = settings.touchpad_scroll,
        },
    },
    cursor = {
        no_warps = true,
    },
})
