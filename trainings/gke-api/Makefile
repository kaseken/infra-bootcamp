# Brings the training environment up or down. Run by the deploy workflow in
# the private kaseken-org repository, which passes environment-specific values:
#
#   make up   VAR_FILE=/path/terraform.tfvars BACKEND_CONFIG=/path/backend.tfbackend
#   make down VAR_FILE=/path/terraform.tfvars BACKEND_CONFIG=/path/backend.tfbackend

EPHEMERAL := terraform/ephemeral

ifndef VAR_FILE
$(error VAR_FILE is required)
endif
ifndef BACKEND_CONFIG
$(error BACKEND_CONFIG is required)
endif

# Argo CD follows the branch that is checked out (or the commit, if detached).
GITOPS_REVISION ?= $(shell git symbolic-ref -q --short HEAD || git rev-parse HEAD)

TF      := terraform -chdir=$(EPHEMERAL)
TF_VARS := -var-file=$(abspath $(VAR_FILE)) -var=gitops_revision=$(GITOPS_REVISION)

.PHONY: up down init wait-ready wait-lb-deleted

# Creates everything, then waits until the API and database are ready over HTTPS.
up: init
	$(TF) apply -input=false -auto-approve $(TF_VARS)
	$(MAKE) wait-ready

# Deletes the Argo CD application first, so that its Gateway (and the load
# balancer GKE created for it) is removed before the cluster is destroyed.
down: init
	$(TF) destroy -input=false -auto-approve $(TF_VARS) -target=helm_release.root_app
	$(MAKE) wait-lb-deleted
	$(TF) destroy -input=false -auto-approve $(TF_VARS)

init:
	$(TF) init -input=false -backend-config=$(abspath $(BACKEND_CONFIG))

wait-ready:
	@host=$$($(TF) output -raw api_hostname); \
	echo "Waiting for https://$$host/readyz ..."; \
	for i in $$(seq 1 60); do \
	  if curl -fsS --max-time 10 -o /dev/null "https://$$host/readyz"; then echo "Ready."; exit 0; fi; \
	  sleep 20; \
	done; \
	echo "Timed out waiting for https://$$host/"; exit 1

# The load balancer is gone once the global address has no users.
wait-lb-deleted:
	@echo "Waiting for the load balancer to be deleted ..."; \
	for i in $$(seq 1 60); do \
	  users=$$(gcloud compute addresses describe api --global --format='value(users)' 2>/dev/null) || { echo "Address not found."; exit 0; }; \
	  if [ -z "$$users" ]; then echo "Deleted."; exit 0; fi; \
	  sleep 20; \
	done; \
	echo "Timed out waiting for the load balancer to be deleted"; exit 1
