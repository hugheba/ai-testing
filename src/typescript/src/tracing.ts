/**
 * OTel → Langfuse tracing setup for TypeScript notebooks.
 *
 * Import `setupTracing()` in the first code cell (after config block).
 * Reads connection details from environment variables injected by the devcontainer.
 * Gracefully degrades if Langfuse is unavailable.
 */

import { NodeSDK } from "@opentelemetry/sdk-node";
import { OTLPTraceExporter } from "@opentelemetry/exporter-trace-otlp-http";

export interface TracingConfig {
  langfuseProject?: string;
  host?: string;
  publicKey?: string;
  secretKey?: string;
}

let sdk: NodeSDK | null = null;

export function setupTracing(config: TracingConfig = {}): boolean {
  const host =
    config.host || process.env.LANGFUSE_HOST || "";
  const publicKey =
    config.publicKey || process.env.LANGFUSE_PUBLIC_KEY || "";
  const secretKey =
    config.secretKey || process.env.LANGFUSE_SECRET_KEY || "";

  if (!host) {
    console.warn(
      "LANGFUSE_HOST not set — tracing disabled. Run inside the devcontainer."
    );
    return false;
  }

  try {
    const otlpEndpoint =
      process.env.LANGFUSE_OTEL_ENDPOINT ||
      `${host}/api/public/otel/v1/traces`;

    const exporter = new OTLPTraceExporter({
      url: otlpEndpoint,
      headers: {
        Authorization: process.env.LANGFUSE_OTEL_AUTH ||
          `Basic ${Buffer.from(`${publicKey}:${secretKey}`).toString("base64")}`,
      },
    });

    sdk = new NodeSDK({
      traceExporter: exporter,
      serviceName: config.langfuseProject || "ai-testing-default",
    });

    sdk.start();
    console.log(`Tracing configured → ${host} (project: ${config.langfuseProject || "ai-testing-default"})`);
    return true;
  } catch (err) {
    console.warn(`Failed to configure tracing: ${err} — continuing without it.`);
    return false;
  }
}

export function shutdownTracing(): Promise<void> {
  if (sdk) {
    return sdk.shutdown();
  }
  return Promise.resolve();
}
