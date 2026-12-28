# TP 15 DevOps :Introduction à Kubernetes : Pods, Deployments et Services

Docker fournit le pilote utilisé par Minikube pour créer le cluster. Kubernetes déploie Nginx et maintient le nombre demandé de Pods grâce au Deployment et à son ReplicaSet.

## 1. Démarrer le cluster

```bash
minikube version
minikube start --driver=docker
kubectl cluster-info
kubectl get nodes
kubectl describe node minikube
```

Le nœud doit être `Ready`. Pour reproduire tout le TP automatiquement sur un cluster de test, exécuter `bash test.sh` avec kubectl, jq, curl et Google Chrome. Le script crée puis supprime son espace de noms `tp15`. Les commandes suivantes permettent de suivre le TP manuellement.

## 2. Observer un Pod autonome

```bash
kubectl apply -f pod-nginx.yaml
kubectl wait --for=condition=Ready pod/mon-premier-pod --timeout=180s
kubectl get pods
kubectl describe pod mon-premier-pod
kubectl port-forward pod/mon-premier-pod 8080:80
```

Ouvrir [localhost:8080](http://localhost:8080), puis arrêter la redirection avec Ctrl+C.

![Page Nginx du Pod autonome](captures/nginx.png)

```bash
kubectl logs mon-premier-pod
kubectl delete pod mon-premier-pod
kubectl get pods
```

Aucun contrôleur ne recrée ce Pod après sa suppression.

## 3. Passer de 3 à 5 puis à 1 réplica

```bash
kubectl apply -f deployment-nginx.yaml
kubectl rollout status deployment/deployment-nginx
kubectl get pods
kubectl scale deployment deployment-nginx --replicas=5
kubectl rollout status deployment/deployment-nginx
kubectl get pods
kubectl scale deployment deployment-nginx --replicas=1
kubectl rollout status deployment/deployment-nginx
kubectl get pods
```

Le sélecteur et le modèle du Deployment utilisent le même label `app: nginx`. La sonde HTTP vérifie que le port 80 répond.

## 4. Vérifier le remplacement automatique

Supprimer le dernier Pod en remplaçant `NOM_DU_POD` par son nom réel.

```bash
kubectl delete pod NOM_DU_POD
kubectl get pods
kubectl describe deployment deployment-nginx
```

[Exécution sur Minikube](https://github.com/ilhamayouchi/tp15devops/actions/runs/52311658890) · [Résultats détaillés](captures/verification.txt) · [Événements Kubernetes](captures/events.txt) · [Logs Nginx](captures/logs.txt)

Le ReplicaSet a remplacé `deployment-nginx-9f67f6d56-42mvp` par `deployment-nginx-9f67f6d56-hj9dx`. Le nouveau Pod a répondu à la requête HTTP. Avec un seul réplica, une interruption est possible pendant le remplacement.

![Nginx après remplacement](captures/remplacement.png)

Pour terminer la manipulation manuelle, exécuter `kubectl delete -f deployment-nginx.yaml` puis `minikube stop`.
