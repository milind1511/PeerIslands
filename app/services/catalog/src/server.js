'use strict';

const express = require('express');
const morgan = require('morgan');
const client = require('prom-client');

const app = express();
const port = process.env.PORT || 8080;
const serviceName = process.env.SERVICE_NAME || 'catalog-service';
const version = process.env.SERVICE_VERSION || '1.0.0';

const catalogItems = [
  { id: 'c001', name: 'Azure AKS Starter Pack', price: 199.0 },
  { id: 'c002', name: 'Terraform Security Review', price: 499.0 },
  { id: 'c003', name: 'Grafana Dashboard Bundle', price: 149.0 }
];

const register = new client.Registry();
client.collectDefaultMetrics({ register });

const requestHistogram = new client.Histogram({
  name: 'http_request_duration_seconds',
  help: 'Histogram of HTTP request durations in seconds by route',
  labelNames: ['method', 'route', 'status_code'],
  buckets: [0.05, 0.1, 0.2, 0.5, 1, 2]
});
register.registerMetric(requestHistogram);

app.use(morgan('combined'));
app.use((req, res, next) => {
  const end = requestHistogram.startTimer({ method: req.method, route: req.path });
  res.on('finish', () => end({ status_code: res.statusCode }));
  next();
});

app.get('/healthz', (_req, res) => {
  res.status(200).json({ status: 'ok', service: serviceName, version });
});

app.get('/api/v1/catalog', (_req, res) => {
  res.json({ service: serviceName, version, items: catalogItems });
});

app.get('/metrics', async (_req, res) => {
  res.set('Content-Type', register.contentType);
  res.send(await register.metrics());
});

app.listen(port, () => {
  console.log(`${serviceName} listening on port ${port}`);
});
