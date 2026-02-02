# Stage 1: Build stage
FROM node:20-alpine AS builder

# Set working directory
WORKDIR /app

# Install dependencies
COPY package*.json ./
RUN npm install --omit=dev

# Copy the rest of the app
COPY . .

# Stage 2: Production image
FROM node:20-alpine

# Create a non-root user
# RUN addgroup -S appgroup && adduser -S appuser -G appgroup

# Set working directory
WORKDIR /app

# Copy dependencies and source from builder
COPY --from=builder /app /app

# Expose app port
EXPOSE 3000

# Expose prometheus port
EXPOSE 9464

# Healthcheck (optional but recommended)
# HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
#   CMD wget -q --spider http://localhost:3000/ || exit 1

# Use non-root user
# USER appuser

# Start app
CMD ["node", "server.js"]
