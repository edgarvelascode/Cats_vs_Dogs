class_name FightInput
extends RefCounted
## What one player, or the computer, is pressing during one frame.

var move := 0.0 ## -1 is left, 1 is right.
var guard := false ## True for as long as Guard is held.
var hop := false ## These are true only on the frame they are pressed.
var quick := false
var heavy := false
var toss := false
var special := false
var big_move := false
