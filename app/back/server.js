require("./instrumentation");

const express = require("express");
const cors = require("cors");
const bodyParser = require("body-parser");
const requestLogger = require("./requestLogger");
const { trace, context, propagation } = require("@opentelemetry/api");
const { recordStartup, requestDurationHistogram, requestCounter, httpErrorCounter, httpCounter } = require("./metrics");
const os = require("os");
const { Worker } = require("worker_threads");

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(bodyParser.json());
app.use(requestLogger);

app.use((req, res, next) => {
	const start = performance.now();

	res.on("finish", () => {
		const duration = performance.now() - start;
    
		requestDurationHistogram.record(duration, {
			method: req.method,
			route: req.path,
			status_code: res.statusCode,
		});

		requestCounter.add(1, {
			method: req.method,
			route: req.path,
			status_code: res.statusCode,
		});
	});

	next();
});

function recordMetric(counter, statusCode) {
	counter.add(1, { http_status_code: statusCode });
}

/*
app.get("/metrics", (req, res) => {
	const tracer = trace.getTracer("default");
	const parentContext = propagation.extract(context.active(), req.headers);

	tracer.startActiveSpan("metrics_route", { kind: 1 }, parentContext, (span) => {
		span.setAttribute("metrics.requested", true);
		span.setStatus({ code: 1 });
		span.end();

		res.setHeader("Content-Type", "text/plain");
		// send all metrics in Prometheus format
		res.send(`
      # HELP request_duration_seconds Duration of HTTP requests in seconds
      # TYPE request_duration_seconds histogram 
      ${requestDurationHistogram.toString()}
      # HELP request_count Total number of HTTP requests
      # TYPE request_count counter  
      ${requestCounter.toString()}
      # HELP login_count Total number of login attempts
      # TYPE login_count counter
      ${loginCounter.toString()}
      # HELP login_error_count Total number of failed login attempts
      # TYPE login_error_count counter
      ${loginErrorCounter.toString()}`);
    span.end();
	});
});
*/

app.post("/post/200", (req, res) => {
	const tracer = trace.getTracer("default");
	const parentContext = propagation.extract(context.active(), req.headers);

	tracer.startActiveSpan("success_route", { kind: 1 }, parentContext, (span) => {
		span.setAttribute("response.status", "success");
		span.setStatus({ code: 1 });
		span.end();
		res.status(200).json({ message: "Request was successful" });
	});
});

app.post("/post/500", (req, res) => {
	const tracer = trace.getTracer("default");
	const parentContext = propagation.extract(context.active(), req.headers);

	tracer.startActiveSpan("error_route", { kind: 1 }, parentContext, (span) => {
		try {
			throw new Error("Simulated server error");
		} catch (err) {
			const statusCode = 500;

			recordMetric(httpErrorCounter, statusCode);
			span.recordException(err);
			span.setStatus({ code: 2, message: err.message });
			span.end();

			res.status(statusCode).json({ message: err.message });
		}
	});
});

app.get("/get/100", (req, res) => {
	const tracer = trace.getTracer("default");
	const parentContext = propagation.extract(context.active(), req.headers);

	tracer.startActiveSpan("success_route", { kind: 1 }, parentContext, (span) => {
		span.setAttribute("response.status", "success");
		span.setStatus({ code: 1 });
		span.end();
		res.status(200).json({ message: "Request was successful" });
	});
});

app.get("/get/404", (req, res) => {
	const tracer = trace.getTracer("default");
	const parentContext = propagation.extract(context.active(), req.headers);

	tracer.startActiveSpan("not_found_route", { kind: 1 }, parentContext, (span) => {
		const statusCode = 404;

		recordMetric(httpErrorCounter, statusCode);
		span.setAttribute("response.status", "not_found");
		span.setStatus({ code: 2, message: "Not Found" });
		span.end();
		res.status(statusCode).json({ message: "Resource not found" });
	});
});

/*
app.post("/login", (req, res) => {
	const tracer = trace.getTracer("default");
	const parentContext = propagation.extract(context.active(), req.headers);

	tracer.startActiveSpan("login_route", { kind: 1 }, parentContext, (span) => {
		const { email, password } = req.body;
		const isValidUser = email === "yaxu@amundi.com" && password === "yaxu123";
		const statusCode = isValidUser ? 200 : 401;

		span.setAttribute("user.email", email);
		span.setAttribute("auth.success", isValidUser);
		span.setAttribute("http.status_code", statusCode);

		if (isValidUser) {
			recordMetric(loginCounter, statusCode);
			span.setStatus({ code: 1 });
			res.status(statusCode).json({ message: "Login successful" });
		} else {
			recordMetric(httpErrorCounter, statusCode);
			span.setStatus({ code: 2, message: "Unauthorized" });
			res.status(statusCode).json({ message: "Invalid email or password" });
		}

		span.end();
	});
});
*/

/*
app.post("/register", (req, res) => {
	const tracer = trace.getTracer("default");
	const parentContext = propagation.extract(context.active(), req.headers);

	tracer.startActiveSpan("register_route", { kind: 1 }, parentContext, (span) => {
		try {
			throw new Error("Something went wrong during registration");

			const { email, password } = req.body;
			const isValidEmail = email && email.includes("@");
			const isValidPassword = password && password.length >= 6;

			span.setAttribute("user.email", email);
			span.setAttribute("auth.validEmail", isValidEmail);
			span.setAttribute("auth.validPassword", isValidPassword);

			if (isValidEmail && isValidPassword) {
				span.setStatus({ code: 1 });
				res.status(201).json({ message: "Registration successful" });
				span.end();
			} else {
				span.setStatus({ code: 2, message: "Bad Request" });
				res.status(400).json({ message: "Invalid email or password" });
				span.end();
			}
		} catch (err) {
			const statusCode = 500;

			recordMetric(registerErrorCounter, statusCode);
			span.recordException(err);
			span.setStatus({ code: 2, message: err.message });
			span.end();

			res.status(statusCode).json({ message: "Internal server error" });
			return;
		}
	});
});
*/

app.get("/health", (req, res) => {
	const tracer = trace.getTracer("default");
	const parentContext = propagation.extract(context.active(), req.headers);

	tracer.startActiveSpan("health_check_route", { kind: 1 }, parentContext, (span) => {
		span.setAttribute("health.status", "ok");
		span.setStatus({ code: 1 });
		span.end();

		res.status(200).json({ status: "ok" });
	});
});

app.get("/stress-cpu", (req, res) => {
	const tracer = trace.getTracer("default");
	const parentContext = propagation.extract(context.active(), req.headers);

	tracer.startActiveSpan("stress_cpu_route", { kind: 1 }, parentContext, (span) => {
		let usageSamples = [];
		let measuring = true;

		const measureInterval = setInterval(() => {
			if (measuring) {
				usageSamples.push(getCpuUsagePercent());
			}
		}, 200);

		const start = performance.now();
		const numThreads = os.cpus().length;
		let completed = 0;
		let totalSum = 0;

		for (let i = 0; i < numThreads; i++) {
			const worker = new Worker("./cpuWorker.js");

			worker.on("message", (msg) => {
				totalSum += msg.sum;
				completed++;

				if (completed === numThreads) {
					measuring = false;
					clearInterval(measureInterval);

					const duration = performance.now() - start;
					const avgDuring = usageSamples.reduce((a, b) => a + b, 0) / usageSamples.length;

					span.setAttribute("cpu.stress.duration", duration);
					span.setAttribute("cpu.usage_percent.during", avgDuring);
					span.setStatus({ code: 1 });
					span.end();

					res.status(200).json({
						message: "Full CPU stress test completed",
						sum: totalSum,
						duration,
						avgCpuUsageDuringStress: avgDuring.toFixed(2),
					});
				}
			});

			worker.on("error", (err) => {
				measuring = false;
				clearInterval(measureInterval);

				span.recordException(err);
				span.setStatus({ code: 2, message: err.message });
				span.end();
				res.status(500).json({ message: "Worker error" });
			});
		}
	});
});

let lastCpuTimes = os.cpus().map((cpu) => ({ ...cpu.times }));

function getCpuUsagePercent() {
	const cpus = os.cpus();

	const usages = cpus.map((cpu, i) => {
		const oldTimes = lastCpuTimes[i];
		const newTimes = cpu.times;

		const oldTotal = Object.values(oldTimes).reduce((a, b) => a + b, 0);
		const newTotal = Object.values(newTimes).reduce((a, b) => a + b, 0);

		const totalDiff = newTotal - oldTotal;
		const idleDiff = newTimes.idle - oldTimes.idle;

		const usagePercent = ((totalDiff - idleDiff) / totalDiff) * 100;

		return usagePercent;
	});

	lastCpuTimes = cpus.map((cpu) => ({ ...cpu.times }));

	return usages.reduce((a, b) => a + b, 0) / usages.length;
}

setInterval(() => {
	const avgUsage = getCpuUsagePercent();
	process.stdout.write(`[CPU] ${new Date().toISOString()} - CPU Average: ${avgUsage.toFixed(2)}%   \r`);
}, 1000);

app.listen(PORT, () => {
	recordStartup();
	console.log(`✅ Server running on http://localhost:${PORT}`);
});
