extends Resource
## 所有实例共享的只读参数。距离按像素，时间按秒。

@export_group("Run")
@export_range(1, 600) var speed: float = 200.0
@export_range(1, 6000) var acceleration: float = 2200.0
@export_range(1, 6000) var braking: float = 3000.0

@export_group("Jump")
@export_range(1, 5000) var gravity: float = 1700.0
@export_range(1, 1200) var max_fall_speed: float = 720.0
@export_range(1, 1200) var jump_speed: float = 550.0
@export_range(1, 1200) var short_jump_speed: float = 300.0
@export_range(0, 0.3, 0.01) var coyote_time: float = 0.08
@export_range(0, 0.3, 0.01) var jump_buffer: float = 0.1

@export_group("Roll")
@export_range(1, 1200) var roll_speed: float = 360.0
@export_range(0.05, 1, 0.01) var roll_duration: float = 0.25
@export_range(0.05, 2, 0.01) var roll_cooldown: float = 0.65
@export_range(0, 1, 0.01) var invulnerability: float = 0.17
