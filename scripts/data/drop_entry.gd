class_name DropEntry
extends Resource
## One possible drop in a DropTable.

## What drops: "scrap" or "health".
@export var kind: String = "scrap"
## Relative chance against the other entries in the table.
@export var weight: float = 1.0
@export var min_amount: int = 1
@export var max_amount: int = 1
