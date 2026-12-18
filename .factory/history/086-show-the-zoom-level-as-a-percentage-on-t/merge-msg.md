GraphEdit's zoom reset button showed only a "1" icon, giving no feedback
about the current zoom level. Repurpose the built-in button: it now reads
the zoom as a percentage (100%, 150%, ...), with the icon cleared and the
width pinned so the toolbar doesn't shift. Clicking still resets the zoom
to 1.0 and the text follows. GraphEdit has no zoom-changed signal, so the
zoom is polled in _process and written only when it changes.
