-include .env
export

# setup for docker-compose-ci build directory
# delete "build" directory to update docker-compose-ci

ifeq (,$(wildcard ./build/))
    $(shell git submodule update --init --remote)
endif

EXTENSION=KnowledgeGraph

# docker images
MW_VERSION?=1.43
PHP_VERSION?=8.3
DB_TYPE?=mysql
DB_IMAGE?="mariadb:11.2"

# extensions
SMW_VERSION?=7.4.1

# composer
# Enables "composer update" inside of extension
COMPOSER_EXT?=true

# nodejs
# Enables node.js related tests and "npm install"
# NODE_JS?=true

# check for build dir and git submodule init if it does not exist
include build/Makefile

# TEMPORARY: MediaWiki 1.47 makes Parsoid the default parser, so SMW stores no in-text
# annotations and only the last parser function call of a page. Switch back to the legacy
# parser on 1.47 until SMW supports Parsoid, see
# https://github.com/SemanticMediaWiki/SemanticMediaWiki/issues/7205
ifeq ($(MW_VERSION),1.47)
composer-test composer-test-coverage: .smw-legacy-parser

.PHONY: .smw-legacy-parser
.smw-legacy-parser: .init
	$(compose-exec-wiki) bash -c "grep -q wgUseParsoidParser LocalSettings.php || echo '\$$wgUseParsoidParser = false;' >> LocalSettings.php"
endif

.PHONY: composer-phan
composer-phan: .init ## Run Phan static analysis
	$(compose-exec-wiki) bash -c "cd $(EXTENSION_FOLDER) && composer phan $(COMPOSER_PARAMS)"

.PHONY: composer-phan-update-baseline
composer-phan-update-baseline: .init ## Re-generate baseline and fix indentation for PHPCS
	$(compose-exec-wiki) bash -c "cd $(EXTENSION_FOLDER) && composer phan -- --save-baseline=.phan/baseline.php"
	unexpand --first-only -t 4 .phan/baseline.php > /tmp/baseline.php && mv /tmp/baseline.php .phan/baseline.php

# Extend ci-coverage to also run phan (aligned with SemanticResultFormats / PageForms)
ci-coverage: composer-phan
