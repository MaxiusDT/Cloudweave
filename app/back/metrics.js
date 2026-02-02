const { metrics } = require("@opentelemetry/api");
const { performance } = require("perf_hooks");

const meter = metrics.getMeter("default");
let startupDuration = undefined;

const startupGauge = meter.createObservableGauge("startup_time_ms", {
	description: "Startup duration in milliseconds",
  unit: "ms",
  valueType: "double",
  aggregation: "last_value",
});

startupGauge.addCallback((observableResult) => {
	if (startupDuration !== undefined) {
		observableResult.observe(startupDuration);
	}
});

const uptimeGauge = meter.createObservableGauge("uptime_ms", {
  description: "Application uptime in milliseconds",
  unit: "ms",
  valueType: "double",
  aggregation: "last_value",
});

uptimeGauge.addCallback((observableResult) => {
  observableResult.observe(process.uptime() * 1000);
});

const requestDurationHistogram = meter.createHistogram("http_request_duration_ms", {
  description: "Duration of HTTP requests",
  unit: "ms",
});

const requestCounter = meter.createCounter("http_requests_total", {
	description: "Total number of HTTP requests",
	unit: "1",
	valueType: "int",
});

const httpErrorCounter = meter.createCounter("http_error_total", {
	description: "Number of failed HTTP requests",
	unit: "1",
	valueType: "int",
});

function recordStartup() {
	startupDuration = performance.now();
}

module.exports = {
	recordStartup,
  startupGauge,
	uptimeGauge,
  requestDurationHistogram,
	requestCounter,
	httpErrorCounter,
};
