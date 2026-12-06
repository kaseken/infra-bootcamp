# Brings the training environment up or down. Run by the deploy workflow in
# the private kaseken-org repository, which passes environment-specific values:
#
#   make up   VAR_FILE=/path/terraform.tfvars BACKEND_CONFIG=/path/backend.tfbackend
#   make down VAR_FILE=/path/terraform.tfvars BACKEND_CONFIG=/path/backend.tfbackend

PLATFORM := terraform/20-platform

ifndef VAR_FILE
$(error VAR_FILE is required)
endif
ifndef BACKEND_CONFIG
$(error BACKEND_CONFIG is required)
endif

TF := terraform -chdir=$(PLATFORM)

.PHONY: up down init

up: init
	$(TF) apply -input=false -auto-approve -var-file=$(abspath $(VAR_FILE))

down: init
	$(TF) destroy -input=false -auto-approve -var-file=$(abspath $(VAR_FILE))

init:
	$(TF) init -input=false -backend-config=$(abspath $(BACKEND_CONFIG))
