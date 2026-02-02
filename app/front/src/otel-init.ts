import { WebTracerProvider } from '@opentelemetry/sdk-trace-web';
import { BatchSpanProcessor } from '@opentelemetry/sdk-trace-base';
import { OTLPTraceExporter } from '@opentelemetry/exporter-trace-otlp-http';
import { ZoneContextManager } from '@opentelemetry/context-zone';

const exporter = new OTLPTraceExporter({
  url: 'http://localhost:4318/v1/traces', // ton collector
});

const provider = new WebTracerProvider({
  spanProcessors: [new BatchSpanProcessor(exporter, {})],
});
provider.register({
  contextManager: new ZoneContextManager(),
});

export const tracer = provider.getTracer('angular-frontend');
