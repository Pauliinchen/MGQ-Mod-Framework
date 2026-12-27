# MGQ Paradox Mod Framework: the parts you can patch

Written by `GameScript/Tests/parts_table_test.rb`, which opens each of the framework's screens in the test driver; do not edit it by hand.
`docs/ui/patch.md` in the framework's repository tells how `UI.patch` names these parts: by an id, by a type inside an id, or both, such as `"#mf_mods_side text"`.

## Mod List

`UI.patch "#mf_mods"`

| Id | Type |
|---|---|
| `#mf_mods` | window |
| `#mf_mods_list` | list |
| `#mf_mods_side` | stack |
| `#mf_mods_text` | paper |
| `#mf_mods_keys` | key_help |
| `#mf_mods_notice` | alert |
| `#mf_restart_bar` | alert |

Types: `Mod_Framework::Mods::ModsScreen`, `alert`, `button`, `key_help`, `lines`, `list`, `paper`, `stack`, `text`, `window`.

Exposed values: none.

## Mod browser

`UI.patch "#mf_browser"`

| Id | Type |
|---|---|
| `#mf_browser` | window |
| `#mf_browser_bar` | paper |
| `#mf_browser_tabs` | tabs |
| `#mf_browser_mods_tab` | tab |
| `#mf_browser_collections_tab` | tab |
| `#mf_browser_view` | button |
| `#mf_browser_update_all` | button |
| `#mf_browser_refresh` | button |
| `#mf_browser_search` | text_field |
| `#mf_browser_filters_button` | button |
| `#mf_browser_filters` | drawer |
| `#mf_browser_filter_rows` | Mod_Framework::Mods::BrowserFilters |
| `#mf_browser_filter_list` | list |
| `#mf_browser_mods` | paper |
| `#mf_browser_cards` | list |

Types: `Mod_Framework::Mods::BrowserFilters`, `Mod_Framework::Mods::ModBrowser`, `button`, `drawer`, `list`, `paper`, `stack`, `tab`, `tabs`, `text`, `text_field`, `window`.

Exposed values: none.

## Settings > Mods

`UI.patch "#mf_mod_options"`

| Id | Type |
|---|---|
| `#mf_mod_options` | window |
| `#mf_mod_options_mods` | list |
| `#mf_mod_options_note` | text |
| `#mf_mod_options_list` | options_list |

Types: `Mod_Framework::ModOptions`, `list`, `options_list`, `stack`, `text`, `window`.

Exposed values: none.

## Settings > Keybinds

`UI.patch "#mf_hotkeys"`

| Id | Type |
|---|---|
| `#mf_hotkeys` | window |
| `#mf_hotkeys_rows` | options_list |

Types: `Mod_Framework::HotkeysPage`, `Mod_Framework::HotkeysWindow`, `options_list`, `window`.

Exposed values: none.

## Settings > Display

`UI.patch "#mf_display"`

| Id | Type |
|---|---|
| `#mf_display` | window |
| `#mf_display_rows` | options_list |

Types: `Mod_Framework::DisplayPage`, `options_list`, `window`.

Exposed values: none.

## The title's Mods box

`UI.patch "#mf_title_mods"`

| Id | Type |
|---|---|
| `#mf_title_mods` | window |
| `#mf_title_mods_list` | list |

Types: `Mod_Framework::Mods::TitleModsBox`, `list`, `stack`, `text`, `window`.

Exposed values: none.

## The save's mods dialog

`UI.patch "#mods_save_check"`

| Id | Type |
|---|---|
| `#mods_save_check` | dialog |
| `#mods_save_rows` | list |

Types: `Mod_Framework::Mods::SaveModsDialog`, `button`, `dialog`, `list`, `progress`, `stack`, `text`.

Exposed values: none.

## Equipment Window

`UI.patch "#ew_equipment_window"`

| Id | Type |
|---|---|
| `#ew_equipment_window` | window |
| `#ew_pages` | slides |
| `#ew_character` | slide |
| `#ew_buttons` | stack |
| `#ew_stats` | paper |
| `#ew_gear` | slide |
| `#ew_name` | text |
| `#ew_slots` | list |
| `#ew_summary` | aside |
| `#ew_summary_gems` | slot_row |
| `#ew_details` | slide |
| `#ew_detail_tabs` | tabs |
| `#ew_info` | tab |
| `#ew_gems` | tab |
| `#ew_tab_gems` | lines |
| `#ew_keys` | key_help |

Types: `Equipment_Window::EquipWindow`, `aside`, `button`, `divider`, `group`, `header`, `icon`, `image`, `key_help`, `lines`, `list`, `paper`, `slide`, `slides`, `slot`, `slot_row`, `stack`, `stat_grid`, `tab`, `tabs`, `tabs_header`, `tabs_subheader`, `text`, `window`.

Exposed values: `actor`, `item`.

## Leader HUD

`UI.patch "#lh_leader_hud"`

| Id | Type |
|---|---|
| `#lh_leader_hud` | hud |

Types: `Mod_Framework::Additions::LeaderHud::Frame`, `avatar`, `hud`, `paper`, `progress`, `stack`, `text`, `unit_frame`.

Exposed values: none.

## Bar

`UI.patch "#bar"`

| Id | Type |
|---|---|
| `#bar` | hud |
| `#bar_box` | paper |
| `#bar_slots` | stack |
| `#bar_buttons` | stack |
| `#mf_message_log_button` | Mod_Framework::Additions::Bar::BarButton |
| `#quests_button` | Mod_Framework::Additions::Bar::BarButton |
| `#bar_party` | stack |

Types: `Mod_Framework::Additions::Bar::BarButton`, `Mod_Framework::Additions::Bar::BoxShadow`, `Mod_Framework::Additions::Bar::View`, `Mod_Framework::Additions::PartyFrames::FrameRow`, `Mod_Framework::Additions::PartyFrames::PartyFrame`, `Mod_Framework::Additions::Quickslots::KeyLabel`, `Mod_Framework::Additions::Quickslots::Quickslot`, `Mod_Framework::Additions::Quickslots::QuickslotFace`, `avatar`, `divider`, `drawn_part`, `hud`, `icon`, `paper`, `progress`, `slot`, `stack`, `text`, `tooltip`.

Exposed values: none.

## Quests

`UI.patch "#mf_quests"`

| Id | Type |
|---|---|
| `#mf_quests` | window |
| `#mf_quests_page` | page_view |

Types: `Mod_Framework::Additions::Quests::QuestsWindow`, `key_help`, `page_head`, `page_pane`, `page_view`, `stack`, `text`, `window`.

Exposed values: none.

## The game's windows

A game window is named by its class, and a command of a command window by its symbol inside it, such as `"Window_MenuCommand #equip"`. Any game window takes `set` with `opacity:`, `anchor:`, `at:`, `width:`, `height:`, `theme:` and `movable:`; the rows of a list window take `name_color:`, `name:`, `grey:` and `line_above:` through `rows`.

### The title's commands

`UI.patch "Window_TitleCommand"`

| Id | Type |
|---|---|
| `#new_game` | command |
| `#continue` | command |
| `#auto_continue` | command |
| `#call_library_h` | command |
| `#shutdown` | command |

Types: `command`.

Exposed values: none.

### The menu's commands

`UI.patch "Window_MenuCommand"`

| Id | Type |
|---|---|
| `#item` | command |
| `#equip` | command |
| `#stone` | command |
| `#skill` | command |
| `#ability` | command |
| `#status` | command |
| `#formation` | command |
| `#library` | command |
| `#config` | command |
| `#save` | command |
| `#game_end` | command |

Types: `command`.

Exposed values: none.
