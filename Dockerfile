FROM ruby:3.3-bookworm AS  base

ARG URSUS_UID=1000

RUN gem install bundler -v 2.4.22

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update -qq
# Add https support to apt to download yarn & newer node
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get install -y  apt-transport-https

# Add yarn repo and install along with other rails deps
RUN curl -sS https://dl.yarnpkg.com/debian/pubkey.gpg | apt-key add -
RUN echo "deb https://dl.yarnpkg.com/debian/ stable main" | tee /etc/apt/sources.list.d/yarn.list
RUN apt-get update -qq
RUN apt-get install mariadb-client build-essential yarn nodejs chromium-driver libatk-bridge2.0-0 libgtk-3.0 -y

RUN useradd \
    --home-dir /home/ursus \
    --shell /bin/bash \
    --uid ${URSUS_UID} \
    --create-home \
    ursus
USER ursus

WORKDIR /ursus

# Install Ruby Gems
ENV BUNDLE_PATH /usr/local/bundle
COPY --chown=ursus Gemfile ./Gemfile
COPY --chown=ursus Gemfile.lock ./Gemfile.lock
RUN --mount=type=cache,target=/usr/local/bundle/cache \
    BUNDLE_WITHOUT="development,test" bundle install

# Add ursus
COPY --chown=ursus / /ursus
CMD ["bundle", "exec", "rails", "s", "-b", "0.0.0.0"]

EXPOSE 3000



FROM base AS dev

# Install development and test gems
RUN --mount=type=cache,target=/usr/local/bundle/cache bundle install



FROM dev AS prod

ENV RAILS_ENV=production
# assets:precompile doesn't actually need our production SECRET_KEY_BASE, we just need rails to shut up about it
RUN SECRET_KEY_BASE=throwaway bundle exec rails assets:precompile
