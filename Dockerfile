# Compiled here, not on Railway: DI compilation and static assets take many minutes and
# gigabytes. A deploy pulls the finished image, and first boot only installs the database.
FROM php:8.4.29-apache

# The Mage-OS distribution of Magento Open Source, from its own Composer repository: the
# same 2.4.9 base with Adobe's security patches ported, and no Adobe access keys needed.
# upgrade: github mage-os/mageos-magento2
ARG MAGEOS_VERSION=4.2.0

ADD --chmod=0755 https://github.com/mlocati/docker-php-extension-installer/releases/download/2.9.22/install-php-extensions /usr/local/bin/
RUN set -eux; \
	apt-get update; \
	apt-get install -y --no-install-recommends git unzip mariadb-client-core; \
	install-php-extensions bcmath ftp gd intl opcache pdo_mysql soap sockets xsl zip @composer; \
	rm -rf /var/lib/apt/lists/*

RUN printf '%s\n' \
	'memory_limit = 756M' 'upload_max_filesize = 64M' 'post_max_size = 64M' 'max_execution_time = 300' \
	'expose_php = Off' 'realpath_cache_size = 10M' 'realpath_cache_ttl = 7200' \
	'opcache.memory_consumption = 192' 'opcache.interned_strings_buffer = 20' \
	'opcache.max_accelerated_files = 60000' 'opcache.validate_timestamps = 0' \
	> /usr/local/etc/php/conf.d/railway.ini

WORKDIR /var/www/magento
COPY build-config.php /tmp/build-config.php
RUN set -eux; \
	export COMPOSER_ALLOW_SUPERUSER=1; \
	composer create-project --repository-url=https://repo.mage-os.org/ --no-dev --no-interaction --no-progress \
		"mage-os/project-community-edition:$MAGEOS_VERSION" .; \
	composer dump-autoload --no-dev --optimize; \
	rm -rf dev/tests; \
	php -d memory_limit=-1 bin/magento module:enable --all; \
	# Admin two-factor sign-in (passkeys are one of its providers) mails a setup link at the
	# first sign-in, and a new store has no email set up yet, so the admin would be locked out.
	php -d memory_limit=-1 bin/magento module:disable MageOS_PasskeyAuth Magento_TwoFactorAuth; \
	php /tmp/build-config.php add; \
	php -d memory_limit=-1 bin/magento setup:di:compile; \
	php -d memory_limit=-1 bin/magento setup:static-content:deploy -f en_US --jobs 4 \
		--theme Magento/backend --theme MageOS/m137-admin-theme --theme Magento/blank --theme Magento/luma; \
	php /tmp/build-config.php strip; \
	rm -rf var/cache var/page_cache var/view_preprocessed var/log /root/.composer /root/.cache /root/.config /tmp/build-config.php; \
	mkdir -p var; \
	chown -R www-data:www-data app/etc generated pub/media pub/static var

# Apache on Railway's $PORT with pub/ as the site root. Errors go to stdout: Railway
# paints all of stderr red, including Apache's startup notices.
ENV PORT=8080
RUN set -eux; \
	a2enmod rewrite headers expires deflate remoteip; \
	printf 'Listen [::]:${PORT}\nListen 0.0.0.0:${PORT}\n' > /etc/apache2/ports.conf; \
	ln -sfT /dev/stdout /var/log/apache2/error.log; \
	sed -i 's/^ServerTokens OS/ServerTokens Prod/; s/^ServerSignature On/ServerSignature Off/' /etc/apache2/conf-available/security.conf
COPY railway.conf /etc/apache2/sites-available/000-default.conf
COPY railway-health.php /var/www/magento/pub/railway-health.php

COPY --chmod=0755 railway-entrypoint.sh /railway-entrypoint.sh
ENTRYPOINT ["/railway-entrypoint.sh"]
# The PHP image stops Apache with SIGWINCH; Railway sends SIGTERM.
STOPSIGNAL SIGTERM
