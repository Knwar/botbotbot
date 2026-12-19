import { fileURLToPath } from 'node:url';
import { createFakeModel } from './fake-model.ts';

const port = Number(process.env.PORT ?? '8080');
const scenariosDir =
  process.env.FAKE_MODEL_SCENARIOS ?? fileURLToPath(new URL('./scenarios/', import.meta.url));
const maxDelayMs = process.env.FAKE_MODEL_MAX_DELAY_MS ? Number(process.env.FAKE_MODEL_MAX_DELAY_MS) : undefined;

const { server } = createFakeModel(maxDelayMs === undefined ? { scenariosDir } : { scenariosDir, maxDelayMs });
server.listen(port, '0.0.0.0', () => {
  console.log(`fake-model listening on :${String(port)} (scenarios: ${scenariosDir})`);
});

for (const signal of ['SIGTERM', 'SIGINT'] as const) {
  process.on(signal, () => {
    server.close(() => process.exit(0));
    setTimeout(() => process.exit(0), 2000).unref();
  });
}
