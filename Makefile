# ─────────────────────────────────────────────────────────────────────────────
# Cricket Registration – Minikube Deploy
# No registry needed. Images are built directly inside Minikube's Docker daemon.
#
# Quick start:
#   make build
#   make create-secrets ADMIN_USER=admin ADMIN_PASSWORD=secret
#   make deploy
#   make url
# ─────────────────────────────────────────────────────────────────────────────

.PHONY: build create-secrets deploy delete url all

## Step 1 – Build both images inside Minikube's Docker daemon
build:
	@echo ">>> Switching Docker context to Minikube..."
	eval $$(minikube docker-env) && \
	  docker build -t cricket-backend:latest  -f Dockerfile       . && \
	  docker build -t cricket-frontend:latest -f Dockerfile.nginx  .
	@echo ">>> Images built inside Minikube."

## Step 2 – Create the admin credentials Secret
## Usage: make create-secrets ADMIN_USER=admin ADMIN_PASSWORD=yourpassword
create-secrets:
	kubectl create secret generic cricket-admin-secret \
	  --from-literal=username=$(ADMIN_USER) \
	  --from-literal=password=$(ADMIN_PASSWORD) \
	  --dry-run=client -o yaml | kubectl apply -f -
	@echo ">>> Secret 'cricket-admin-secret' applied."

## Step 3 – Deploy all Kubernetes resources
deploy:
	kubectl apply -f k8s/pvc.yaml
	kubectl apply -f k8s/backend.yaml
	kubectl apply -f k8s/frontend.yaml
	@echo ">>> Waiting for pods to be ready..."
	kubectl rollout status deployment/cricket-backend  --timeout=120s
	kubectl rollout status deployment/cricket-frontend --timeout=120s
	@$(MAKE) url

## Tear down all resources
delete:
	kubectl delete -f k8s/ --ignore-not-found
	kubectl delete secret cricket-admin-secret --ignore-not-found
	@echo ">>> All resources deleted."

## Print the access URLs
url:
	@echo ""
	@echo "=========================================="
	@echo "  App  : http://$$(minikube ip):30080/"
	@echo "  Admin: http://$$(minikube ip):30080/admin"
	@echo "=========================================="

## Full workflow in one command
all: build create-secrets deploy
