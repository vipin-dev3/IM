# Stage 1: Build the Flutter Web App
FROM ubuntu:latest AS build

# Install dependencies for Flutter
RUN apt-get update && apt-get install -y \
    curl git unzip xz-utils libglu1-mesa \
    python3 python3-pip

# Install Flutter
RUN git clone https://github.com/flutter/flutter.git /usr/local/flutter
ENV PATH="/usr/local/flutter/bin:/usr/local/flutter/bin/cache/dart-sdk/bin:${PATH}"

# Switch to stable channel
RUN flutter channel stable
RUN flutter upgrade

# Set working directory
WORKDIR /app

# Copy files and build
COPY . .
RUN flutter pub get
RUN flutter build web --release

# Stage 2: Serve with Nginx
FROM nginx:stable-alpine
COPY --from=build /app/build/web /usr/share/nginx/html
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
