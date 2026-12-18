Players had no way to learn the canvas gestures, and Space + drag
panning silently depended on keyboard focus GraphEdit only holds
while nothing else grabbed it.

Add a dimmed controls list under the palette buttons covering
panning, zooming, moving, connecting, disconnecting and deleting,
and grab focus for the GraphEdit on view open and after each palette
press so Space + drag works from the first frame and after Add.

The help label's min width is pinned to 140 px: an autowrap Label
measured at width 0 reports a huge min height, and the resize storm
makes GraphEdit latch a bogus scroll offset.
