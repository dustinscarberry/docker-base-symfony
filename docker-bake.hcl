variable "PHP82_VERSION" {
  default = "php:8.2.36-fpm-alpine"
}

variable "PHP83_VERSION" {
  default = "php:8.3.37-fpm-alpine"
}

variable "PHP84_VERSION" {
  default = "php:8.4.28-fpm-alpine"
}

variable "PHP85_VERSION" {
  default = "php:8.5.13-fpm-alpine"
}

variable "PHP86_VERSION" {
  default = "php:8.6.0-fpm-alpine"
}

target "base" {
  context = "."
  dockerfile = "images/base.dockerfile"
  platforms = ["linux/amd64"]
}

target "extra" {
  context = "."
  dockerfile = "images/extra.dockerfile"
  platforms = ["linux/amd64"]
}

group "default" {
  targets = ["8_3", "8_4", "8_5", "8_3_extra", "8_4_extra", "8_5_extra"]
}

target "8_3" {
  inherits = ["base"]
  args = {
    PHP_VERSION = "${PHP83_VERSION}"
  }
  tags = ["dustinscarberry/symfony:php8.3"]
}

target "8_4" {
  inherits = ["base"]
  args = {
    PHP_VERSION = "${PHP84_VERSION}"
  }
  tags = ["dustinscarberry/symfony:php8.4"]
}

target "8_5" {
  inherits = ["base"]
  args = {
    PHP_VERSION = "${PHP85_VERSION}"
  }
  tags = ["dustinscarberry/symfony:php8.5"]
}

target "8_6" {
  inherits = ["base"]
  args = {
    PHP_VERSION = "${PHP86_VERSION}"
  }
  tags = ["dustinscarberry/symfony:php8.6"]
}

target "8_3_extra" {
  inherits = ["extra"]
  args = {
    PHP_VERSION = "${PHP83_VERSION}"
  }
  tags = ["dustinscarberry/symfony:php8.3-extra"]
}

target "8_4_extra" {
  inherits = ["extra"]
  args = {
    PHP_VERSION = "${PHP84_VERSION}"
  }
  tags = ["dustinscarberry/symfony:php8.4-extra"]
}

target "8_5_extra" {
  inherits = ["extra"]
  args = {
    PHP_VERSION = "${PHP85_VERSION}"
  }
  tags = ["dustinscarberry/symfony:php8.5-extra"]
}

target "8_6_extra" {
  inherits = ["base"]
  args = {
    PHP_VERSION = "${PHP86_VERSION}"
  }
  tags = ["dustinscarberry/symfony:php8.6-extra"]
}