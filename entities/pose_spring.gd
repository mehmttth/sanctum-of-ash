class_name PoseSpring
extends RefCounted
## Closed-form damped spring in pose space. Never integrates a physics body.

var value: Vector3=Vector3.ZERO
var speed: Vector3=Vector3.ZERO

func step(target: Vector3, dt: float, frequency: float, damping: float) -> Vector3:
	if dt<=0.:
		return value
	var decay: float=frequency*damping
	var rate: float=frequency*sqrt(maxf(.0001,1.-damping*damping))
	var c: float=cos(rate*dt)
	var s: float=sin(rate*dt)/rate
	var envelope: float=exp(-decay*dt)
	var displacement: Vector3=value-target
	value=target+(displacement*(c+decay*s)+speed*s)*envelope
	speed=(speed*(c-decay*s)-displacement*frequency*frequency*s)*envelope
	return value

func reset() -> void:
	value=Vector3.ZERO
	speed=Vector3.ZERO
