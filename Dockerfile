# dockerfile for the NFL pass-vs-run prediction API
FROM rocker/r-ver:4.4.2

# system libraries needed by the R packages below
RUN apt-get update -qq && apt-get install -y --no-install-recommends \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    libsodium-dev \
    libfontconfig1-dev \
    libfreetype6-dev \
    libharfbuzz-dev \
    libfribidi-dev \
    libpng-dev \
    libjpeg-dev \
    libtiff5-dev \
    && rm -rf /var/lib/apt/lists/*

# R packages used by api.R
RUN R -e "install.packages(c('plumber', 'tidymodels', 'ranger', 'readr'))"

WORKDIR /app

# API script and the data it fits the model on
COPY api.R /app/api.R
COPY cleaned_data/nfl_pass_run.csv /app/cleaned_data/nfl_pass_run.csv

EXPOSE 8000

# fit model and start the API 
CMD ["R", "-e", "pr <- plumber::plumb('api.R'); pr$run(host = '0.0.0.0', port = 8000)"]