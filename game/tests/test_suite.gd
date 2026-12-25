class_name TestSuite
extends RefCounted
## Base of the test files. Every method that starts with "test_" runs once.

var tree: SceneTree
var failures: Array[String] = []


func check(condition: bool, message := "") -> void:
	if not condition:
		failures.append(message if message else "not true")


func equal(actual: Variant, expected: Variant, message := "") -> void:
	check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


func near(actual: float, expected: float, tolerance: float, message := "") -> void:
	check(absf(actual - expected) <= tolerance, "%s: expected about %.3f, got %.3f" % [message, expected, actual])
