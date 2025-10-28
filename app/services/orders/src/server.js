'use strict';

const express = require('express');
const morgan = require('morgan');
const axios = require('axios');
const client = require('prom-client');

const app = express();
const port = process.env.PORT || 8081;
const serviceName = process.env.SERVICE_NAME || 'orders-service';
const version = process.env.SERVICE_VERSION || '1.0.0';
const catalogBaseUrl = process.env.CATALOG_BASE_URL || 'http://catalog-service:8080';

const register = new client.Registry();
client.collectDefaultMetrics({ register });

const requestHistogram = new client.Histogram({
  name: 'http_request_duration_seconds',
  help: 'Histogram of HTTP request durations in seconds by route',
  labelNames: ['method', 'route', 'status_code'],
  buckets: [0.05, 0.1, 0.2, 0.5, 1, 2]
});
register.registerMetric(requestHistogram);

const orderRequests = new client.Counter({
  name: 'order_requests_total',
  help: 'Total number of order API requests',
  labelNames: ['result']
});
register.registerMetric(orderRequests);

app.use(morgan('combined'));
app.use(express.json());
app.use((req, res, next) => {
  const end = requestHistogram.startTimer({ method: req.method, route: req.path });
  res.on('finish', () => end({ status_code: res.statusCode }));
  next();
});

const orders = [
  { id: 'o1000', customerId: 'cust-01', itemId: 'c001', quantity: 2 },
  { id: 'o1001', customerId: 'cust-02', itemId: 'c003', quantity: 1 },
  { id: 'o1002', customerId: 'cust-03', itemId: 'c002', quantity: 5 }
];

app.get('/healthz', (_req, res) => {
  res.status(200).json({ status: 'ok', service: serviceName, version });
});

app.get('/api/v1/orders', async (_req, res) => {
  try {
    const { data: catalog } = await axios.get(`${catalogBaseUrl}/api/v1/catalog`, { timeout: 2000 });
    const catalogById = new Map(catalog.items.map((item) => [item.id, item]));

    const decorated = orders.map((order) => ({
      ...order,
      item: catalogById.get(order.itemId) || null
    }));

    orderRequests.inc({ result: 'success' });
    res.json({ service: serviceName, version, orders: decorated });
  } catch (error) {
    console.error('Failed to compose order response', error.message);
    orderRequests.inc({ result: 'error' });
    res.status(502).json({
      service: serviceName,
      version,
      error: 'Upstream catalog service unavailable'
    });
  }
});

app.get('/api/v1/orders/summary', (_req, res) => {
  const totalOrders = orders.length;
  const totalItems = orders.reduce((acc, order) => acc + order.quantity, 0);
  res.json({ service: serviceName, version, totalOrders, totalItems });
});

app.get('/metrics', async (_req, res) => {
  res.set('Content-Type', register.contentType);
  res.send(await register.metrics());
});

app.listen(port, () => {
  console.log(`${serviceName} listening on port ${port}`);
});
