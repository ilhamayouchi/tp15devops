#!/usr/bin/env bash
set -euo pipefail
mkdir -p captures
minikube version
kubectl cluster-info
kubectl get nodes
kubectl describe node minikube > captures/noeud.txt
kubectl create namespace tp15
k() { kubectl -n tp15 "$@"; }
capture() {
  k port-forward "$1" 8080:80 > /tmp/tp15-forward.log 2>&1 &
  pid=$!
  curl -fsS --retry 10 --retry-all-errors --retry-delay 1 localhost:8080 | grep 'Welcome to nginx'
  google-chrome --headless --no-sandbox --window-size=960,480 --screenshot="captures/$2.png" http://localhost:8080/
  kill "$pid"
  wait "$pid" || true
}
k apply -f pod-nginx.yaml
k wait --for=condition=Ready pod/mon-premier-pod --timeout=180s
k get pods
k describe pod mon-premier-pod > captures/pod.txt
capture pod/mon-premier-pod nginx
k logs mon-premier-pod > captures/logs.txt
k delete pod mon-premier-pod
test -z "$(k get pods -o name)"
k apply -f deployment-nginx.yaml
check() {
  k rollout status deployment/deployment-nginx --timeout=180s
  for i in {1..60}; do
    if k get pods -l app=nginx -o json | jq -e --argjson n "$1" '(.items|length)==$n and all(.items[]; .metadata.deletionTimestamp==null and .status.containerStatuses[0].ready==true)' >/dev/null; then
      k get deployment
      k get pods
      return 0
    fi
    sleep 2
  done
  return 1
}
check 3
for n in 5 1; do
  k scale deployment deployment-nginx --replicas="$n"
  check "$n"
done
pod() { k get pods -l app=nginx -o jsonpath='{.items[0].metadata.name}'; }
old=$(pod)
k delete pod "$old"
check 1
new=$(pod)
test "$old" != "$new"
echo "$old -> $new"
k describe deployment deployment-nginx > captures/deployment.txt
k get events --sort-by=.metadata.creationTimestamp > captures/events.txt
capture "pod/$new" remplacement
kubectl delete namespace tp15 --wait=false
