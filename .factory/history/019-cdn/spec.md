## Problem
Without a CDN the App Server wastes capacity on files. The model has to show that cost and the relief a CDN gives.

## Acceptance criteria
- **AC1**: With a CDN, 95% of static requests return at the edge and 5% reach the origin
- **AC2**: Without a CDN, static requests use App Server capacity
- **AC3**: The CDN reports GB served per tick for billing

## Constraints and references
- docs/03-simulation-model.md:211-230
- Object Storage is out of the MVP palette, so the App Server is the origin
