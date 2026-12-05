# UR Controller Bug Fix

<!-- drh:show -->
Fixes two game bugs that hit controller players, mostly in Ultimate Rampage.

- **Controller stops when a floor ends.** When someone passes the gate, the game shows the floor bonus
  pop-up for about 5 seconds and puts the controller in menu mode, though the pop-up has no button to
  choose: your hero stops moving while the keyboard still works. With this mod the controller stays in
  play during that pop-up. The pop-up still shows and closes on its own; other menus (revive panel,
  settings) keep the game's menu controls.
- **Chat stuck gray.** If you open the chat right after a floor starts, the game puts the box back to its
  gray hint about a second later: what you type stays gray and Enter does not send it. With this mod the
  box comes back to normal on your next key, and your message sends.

No settings: install it and play. Works alone, and together with Popup Hider and Enter Bomb Fix.
<!-- /drh:show -->

## How it works

- Floor bonus: from the game's "Ultimate Rampage floor complete" event until the next floor starts, the
  mod checks once a frame whether the floor bonus pop-up is the top menu and the controller is in menu
  mode; if so, it puts the controller back in play mode (the game's own
  `SteamInputManager.activateInGameActionLayer`). Outside those few seconds it does nothing.
- Chat: with a controller connected, the game refreshes its button icons a second after each floor
  starts and resets the empty chat box to its hint even while the box is open. An open box in hint mode
  ignores Enter, and only leaves that mode when it gets focus again. On a key press, if the open chat box
  shows the hint color, the mod gives it focus again (the game then clears the hint) and puts back what
  was typed. One check per key press, nothing per frame.

Nothing is pressed, typed, sent to the server or drawn by the mod. It reads game internals (`facade`,
`menuNavigationController`, `steamInputManager`, the HUD chat), so it is `extends` and tested on DRH 19.
