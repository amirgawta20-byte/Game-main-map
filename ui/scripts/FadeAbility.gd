extends RefCounted
class_name FadeAbility
## Dust Veil. The UI does not move the pawn. The game calls try_trigger
## with live health and a count of enemies already inside range.

const DURATION := 3.2
const COOLDOWN := 80.0
const HP_BELOW := 50.0
const ENEMIES_MORE_THAN := 2
const RANGE_M := 4.0

static func try_trigger(hp: float, enemies_within_range: int, cooldown_left: float) -> bool:
	return cooldown_left <= 0.0 and hp < HP_BELOW and enemies_within_range > ENEMIES_MORE_THAN
