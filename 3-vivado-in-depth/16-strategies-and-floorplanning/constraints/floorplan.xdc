## Keep the whole design in one corner of the chip.
create_pblock corner
resize_pblock corner -add {SLICE_X0Y0:SLICE_X35Y49}
add_cells_to_pblock corner -top
