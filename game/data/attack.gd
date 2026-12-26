extends Resource
## 只读招式。时序按每秒 60 个物理步配置，刀光与判定共用三个阶段。

@export_range(1, 120) var windup: int = 5
@export_range(1, 60) var active: int = 5
@export_range(1, 120) var recovery: int = 9
@export_range(1, 1000) var damage: int = 24
@export_range(1, 200) var reach: float = 50.0
@export_range(0, 100) var advance: float = 5.0
@export var heavy: bool = false


func length() -> int:
	return windup + active + recovery


func is_active(frame: int) -> bool:
	return frame >= windup and frame < windup + active


func progress(frame: int) -> float:
	if frame < windup:
		return float(frame) / windup / 3.0
	if is_active(frame):
		return (1.0 + float(frame - windup) / active) / 3.0
	return (2.0 + float(frame - windup - active) / recovery) / 3.0
