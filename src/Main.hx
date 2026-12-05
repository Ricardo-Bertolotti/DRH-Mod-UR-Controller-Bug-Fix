package mods.ur_controller_bug_fix;

import facade.DBFacade;
import mods.api.Context;
import mods.api.Mod;
import mods.api.Subscription;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.text.TextField;

/**
 * Two game bugs that hit controller players:
 *
 * 1. When an Ultimate Rampage floor ends, the game shows its floor bonus pop-up for about 5 seconds and
 *    puts a controller in menu mode meanwhile, though the pop-up has no button to choose: the sticks and
 *    buttons stop moving the hero. The game sets a controller's mode every frame from one switch
 *    (SteamInputManager), so from the "floor complete" event until the next floor starts the mod looks
 *    once a frame (one string compare) and flips the switch back while that pop-up is the top menu. Any
 *    other menu on top (the revive panel, settings) keeps the game's menu mode.
 *
 * 2. About a second after a floor starts, with a controller connected, the game refreshes its button
 *    icons and puts the empty chat box back to its gray hint, even when the chat is open. A focused box
 *    in hint mode ignores Enter and types in gray, and the game only leaves that mode when the box gets
 *    focus again. So on a key press, if the open chat box shows the hint color, the mod gives the box
 *    focus again (the game clears the hint itself) and puts back what was typed; the key then works.
 *
 * Nothing is pressed, typed or sent by the mod.
 */
class Main extends Mod {
	static inline final BONUS_MENU = "INFINITE_REWARD_REPORT_POPUP";

	static inline final FLOOR_COMPLETE = "II_FLOOR_COMPLETE";

	static inline final ESCAPE = 27;

	var ctx:Context;

	var facade:Null<DBFacade>;

	var watching:Bool = false;

	/** The controller was put back in play during this floor bonus: logged once. */
	var freed:Bool = false;

	var subscriptions:Array<Subscription> = [];

	var onFloorCompleteListener:Event->Void;

	override public function init(ctx:Context):Void {
		this.ctx = ctx;
		onFloorCompleteListener = function(_) watch(true);
		subscriptions.push(ctx.onFloorEnter(function(_) watch(false)));
		subscriptions.push(ctx.onTownEnter(function() watch(false)));
	}

	override public function ready(ctx:Context):Void {
		facade = ctx.core.facade;
		facade.eventManager.addEventListener(FLOOR_COMPLETE, onFloorCompleteListener);
		// Capture phase: runs before the chat box handles the key.
		facade.stageRef.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true);
	}

	override public function dispose():Void {
		watch(false);
		for (s in subscriptions)
			s.cancel();
		subscriptions = [];
		if (facade != null) {
			facade.eventManager.removeEventListener(FLOOR_COMPLETE, onFloorCompleteListener);
			facade.stageRef.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true);
		}
		facade = null;
	}

	// Bug 1: controller in menu mode under the floor bonus pop-up.

	function watch(on:Bool):Void {
		if (facade == null || on == watching)
			return;
		watching = on;
		freed = false;
		if (on)
			facade.stageRef.addEventListener(Event.ENTER_FRAME, check);
		else
			facade.stageRef.removeEventListener(Event.ENTER_FRAME, check);
	}

	function check(_):Void {
		var menus = facade.menuNavigationController;
		var input = facade.steamInputManager;
		if (menus == null || input == null || menus.getTopUILayer() != BONUS_MENU
			|| !input.isUsingMenuControlsInsteadOfInGameControls)
			return;
		input.activateInGameActionLayer();
		if (!freed) {
			freed = true;
			ctx.log("floor bonus: controller kept in play");
		}
	}

	// Bug 2: open chat box stuck in its gray hint.

	function onKeyDown(event:KeyboardEvent):Void {
		var stage = facade.stageRef;
		if (event.keyCode == ESCAPE || !Std.isOfType(stage.focus, TextField))
			return;
		var box:TextField = cast stage.focus;
		var chat = facade.hud == null ? null : facade.hud.chatLog;
		if (chat == null || box.textColor != (chat.promptColor : Int) || chat.chatSendButton == null
			|| chat.chatSendButton.root == null || box.parent != chat.chatSendButton.root.parent)
			return;
		var typed = box.text;
		stage.focus = null;
		stage.focus = box;
		box.text = typed;
		box.setSelection(typed.length, typed.length);
		ctx.log("chat: box was stuck in its gray hint, gave it focus again");
	}
}
