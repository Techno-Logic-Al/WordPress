FROM wordpress:php8.2-apache

RUN apt-get update \
    && apt-get install -y --no-install-recommends msmtp-mta ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY docker/wordpress/msmtprc /etc/msmtprc

RUN chmod 644 /etc/msmtprc \
    && printf "sendmail_path=/usr/sbin/sendmail -t -i\n" > /usr/local/etc/php/conf.d/zz-mail.ini
