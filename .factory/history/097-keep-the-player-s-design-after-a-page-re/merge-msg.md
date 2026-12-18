Autosave the player's design to user:// per level so a page refresh
restores the canvas: DesignStore encodes/validates/reads the JSON file
(null on missing, corrupt, wrong-version or empty saves, which fall back
to the standard one-client start), BuildView.show_design redraws nodes,
counts, positions and wires, and Main saves on a 0.5 s tick and at launch.

Headless runs default save_path to "", so tests only touch a save file
when they set a path themselves.
