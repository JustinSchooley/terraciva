// TerraCiv API
// Runtime:   Node.js LTS
// Framework: Hono (https://hono.dev)
// Purpose:   REST API serving GeoJSON from PostGIS _web views
//            Routes follow /api/v1/{schema}/{table} convention
// Status:    Placeholder — scaffolding not yet complete

import { Hono } from 'hono';

const app = new Hono();

app.get('/', (c) => c.text('TerraCiv API — placeholder'));

export default app;
