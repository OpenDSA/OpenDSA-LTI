FROM --platform=$BUILDPLATFORM debian:bookworm-slim AS ca-certs
RUN apt-get update -qq \
  && apt-get install -y --no-install-recommends ca-certificates \
  && test -f /etc/ssl/certs/SSL.com_TLS_ECC_Root_CA_2022.pem \
  && rm -rf /var/lib/apt/lists/*

FROM docker.io/bitnamilegacy/ruby:2.7

MAINTAINER Jihane Najdi <jnajdi@vt.edu>

# Default environment
ARG RAILS_ENV='development'
ARG ODSA_BRANCH='master'
ARG LTI_BRANCH='master'

ENV TZ=America/New_York
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

# Setting the default opendsa Makefile variable ODSA_ENV to 'PROD'
ENV ODSA_ENV='PROD'

ENV BUNDLER_VERSION 2.4.14

ENV RAILS_ENV=$RAILS_ENV
ENV ODSA_BRANCH=$ODSA_BRANCH
ENV LTI_BRANCH=$LTI_BRANCH

# shared-mime-info temporary due to mimemagic issues
RUN echo "deb http://archive.debian.org/debian bullseye main" > /etc/apt/sources.list \
  && apt-get update -o Acquire::Check-Valid-Until=false -qq \
  && apt-get install -y apt-utils build-essential patch cron python2 zlib1g-dev liblzma-dev \
  && apt-get install -y libyaml-dev libevent-dev libxml2 libffi-dev libxslt-dev libmariadb-dev-compat libmariadb-dev \
  && apt-get install -y shared-mime-info \
  && rm -rf /var/apt/lists/*

RUN rm -rf /usr/share/ca-certificates
COPY --from=ca-certs /usr/share/ca-certificates /usr/share/ca-certificates
COPY --from=ca-certs /etc/ca-certificates.conf /etc/ca-certificates.conf
RUN update-ca-certificates --fresh \
  && ln -sf /etc/ssl/certs/ca-certificates.crt /usr/lib/ssl/cert.pem
ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt

# RUN printf 'Package: nodejs\nPin: origin deb.nodesource.com\nPin-Priority: 1001' > /etc/apt/preferences.d/nodesource \
#   && curl -sL https://deb.nodesource.com/setup_18.x | bash -\
#   && apt-get update -qq && apt-get install -qq --no-install-recommends \
#     nodejs \
#   && apt-get upgrade -qq \
#   && apt-get clean \
#   && rm -rf /var/lib/apt/lists/*\
#   && npm install -g yarn@1

RUN gem install bundler -v $BUNDLER_VERSION

RUN mkdir /opendsa-lti && echo "cd /opendsa-lti" >> /root/.bashrc
WORKDIR /opendsa-lti

COPY Gemfile Gemfile
COPY Gemfile.lock Gemfile.lock

RUN bundle lock --add-platform x86_64-linux
RUN bundle install -j4

EXPOSE 80
