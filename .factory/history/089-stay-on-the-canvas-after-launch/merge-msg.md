Run and result now overlay the build canvas instead of replacing it, so the
player watches traffic on the design they built. Dots follow the drawn,
curved wires through pan, zoom and node moves via per-frame wire resampling;
the design locks during a run (palette, - / +, wiring and delete inert)
while the canvas stays movable. Snapshots carry the live server pool so an
app's count shows real capacity, "+ server" joins the count row, and the
HUD clears the toolbar. Closes the separate-screen friction in the core loop.
