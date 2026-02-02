# Step 1: Build the Angular app
FROM node:24-alpine AS builder
 
WORKDIR /front
 
COPY package*.json ./
RUN npm ci
 
COPY . .
 
RUN npm run build
 
# Step 2: Serve the app with a minimal image
FROM node:24-alpine
 
WORKDIR /app
 
# Install a simple static file server
RUN npm install -g serve
 
# Copy built app from builder stage
COPY --from=builder /front/dist/browser ./dist
 
EXPOSE 4200
 
# Serve the app from dist folder on port 4200
CMD ["serve", "-s", "dist", "-l", "4200"]