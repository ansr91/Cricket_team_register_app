Setting up this in Minikube cluster.


# 1. Start Minikube
minikube start

# 2. Build images directly INTO Minikube's Docker (no registry needed)
eval $(minikube docker-env)
docker build -t cricket-backend:latest  -f Dockerfile       .
docker build -t cricket-frontend:latest -f Dockerfile.nginx  .

# 3. Create admin password Secret
kubectl create secret generic cricket-admin-secret \
  --from-literal=username=admin \
  --from-literal=password=yourpassword

# 4. Deploy
kubectl apply -f k8s/pvc.yaml
kubectl apply -f k8s/backend.yaml
kubectl apply -f k8s/frontend.yaml

# Get the URL
echo "http://$(minikube ip):30080/"


Or using the Makefile:

eval $(minikube docker-env)
make build
make create-secrets ADMIN_USER=admin ADMIN_PASSWORD=yourpassword
make deploy
#To forward port using public address
kubectl port-forward svc/cricket-frontend 8080:80 --address 0.0.0.0 &
