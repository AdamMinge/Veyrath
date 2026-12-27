class_name SystemGroups
extends RefCounted
## The simulation's execution order.
##
## Every GECS system must set [member System.group] to one of these names. Each
## tick processes the groups in [constant ORDER]. Within a group, order comes
## from [method System.deps], then from registration order.

const PRE_SIMULATION := "pre_simulation"
const SIMULATION := "simulation"
const POST_SIMULATION := "post_simulation"

const ORDER: Array[String] = [PRE_SIMULATION, SIMULATION, POST_SIMULATION]
