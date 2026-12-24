## The region of the chip that can be exchanged. Its edges follow the clock regions
## and columns, because the chip can only be rewritten in whole frames.
create_pblock effect_area
add_cells_to_pblock [get_pblocks effect_area] [get_cells u_effect]
resize_pblock [get_pblocks effect_area] -add {SLICE_X36Y0:SLICE_X47Y49}
set_property RESET_AFTER_RECONFIG true [get_pblocks effect_area]
set_property SNAPPING_MODE ON [get_pblocks effect_area]
