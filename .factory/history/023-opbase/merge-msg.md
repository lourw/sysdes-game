Replace the ad-hoc add_app boot list with live Operations (docs/03 §7b):
player actions queue an Operation that starts at the next tick, is logged,
and advances once per tick. Provision now boots 60 ticks then passes a
5-tick LB health check before carrying traffic, paying from order time;
remove drops the node from graph and costs in one tick, cancelling and
un-billing servers still booting on it. Running costs are tracked per
node so removal refunds every dollar the node added, leaving no phantom
burn.
