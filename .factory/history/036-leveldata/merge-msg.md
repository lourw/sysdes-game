Add a typed Level view and a LevelValidator so level JSON in
data/levels/ is parsed and shape-checked before the sim reads it.
Every validation error names the file and field, and the test suite
validates and loads every shipped level file, so a broken level can
no longer reach a run. The slice level gains the new schema keys
(client, endpoints, palette, forecast) additively; existing keys are
untouched.
