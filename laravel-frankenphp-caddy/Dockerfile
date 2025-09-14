# --- Stage 1: PHP dependencies (Composer) ---
    FROM composer:2 AS vendor
    WORKDIR /app
    ENV COMPOSER_ALLOW_SUPERUSER=1
    COPY composer.json composer.lock ./
    RUN composer install --no-dev --prefer-dist --no-progress --no-interaction --no-scripts --classmap-authoritative --ignore-platform-reqs
    
    # Optional: if you want an optimized classmap, copy sources and run with -o/-a
    COPY app/ app/
    RUN composer dump-autoload -o -a --no-scripts
    
    # --- Stage 2: Frontend build (Bun) ---
    FROM oven/bun:1 AS assets
    WORKDIR /app
    ENV NODE_ENV=development
    COPY package.json bun.lock* ./
    RUN bun install
    # Copy only what build needs to maximize caching; adjust as needed
    COPY vite.config.js ./
    COPY resources/ resources/
    COPY public/ public/
    
    # Just copy everything from vendor
    # this is because some packages like ziggy only uses composer and no npm package
    # the Vite config tries to resolve vendor/tightenco/ziggy
    # to make sure that this doesn't happen on future builds we will just make it so that vendor is present during build time.
    # COPY --from=vendor /app/vendor /app/vendor
    
    RUN bun run build

    
    # --- Stage 3: Runtime (FrankenPHP base) ---
    FROM dunglas/frankenphp:1-alpine AS runtime
    
    # Switch to root so we can do root things
    WORKDIR /app
    COPY . /app
    
    # Inject built vendor and assets
    COPY --from=vendor /app/vendor /app/vendor
    COPY --from=assets /app/public/build /app/public/build

    RUN ls -la /app
    
    # Permissions and caches & Enable PHP production settings
    RUN php artisan package:discover --ansi \
        && mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
        # needed for coolify healthcheck
        && apk add --no-cache curl wget
    
    EXPOSE 8000
    
    CMD ["frankenphp", "php-server", "public/index.php"]