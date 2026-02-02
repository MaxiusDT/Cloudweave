const { NodeSDK } = require('@opentelemetry/sdk-node');
const { OTLPTraceExporter } = require('@opentelemetry/exporter-trace-otlp-http');
const { PrometheusExporter } = require('@opentelemetry/exporter-prometheus');

const collectorUrl = process.env.OTEL_EXPORTER_OTLP_ENDPOINT || 'http://monitoring-alloy.monitoring.svc.cluster.local:4318/v1/traces';

const traceExporter = new OTLPTraceExporter({
  url: `${collectorUrl}`,
});

const prometheusExporter = new PrometheusExporter(
  { port: process.env.PROMETHEUS_PORT || 9464, endpoint: '/metrics' },
  () => {
    console.log('📊 Prometheus scrape endpoint ready at http://localhost:9464/metrics');
  }
);

const sdk = new NodeSDK({
  traceExporter,
  metricReader: prometheusExporter,
});

sdk.start();
