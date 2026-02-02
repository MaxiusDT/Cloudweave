## Kubernetes Commands Reminder

*   **Get all services in the `argocd` namespace**
    ```bash
    kubectl get svc -n argocd
    ```

*   **Change the type of a service (e.g., `argocd-server` in the `argocd` namespace to `ClusterIP`)**
    ```bash
    kubectl patch svc argocd-server -n argocd -p '{"spec": {"type": "ClusterIP"}}'
    ```

*   **Describe a pod (e.g., `argocd-server-77db66567-4vqkx` in the `argocd` namespace). Useful for debugging.**
    ```bash
    kubectl describe pod argocd-server-77db66567-4vqkx -n argocd
    ```
    
*   **Get the initial admin password for ArgoCD**
    ```bash
    kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
    ```

*   **Get the initial admin password for Keycloak**
    ```bash
    kubectl get secret -n keycloak <nom-du-secret> -o jsonpath='{.data.admin-password}' | base64 -d
    ```

*   **Seal a secret using `kubeseal`**
    ```bash
    kubeseal --controller-name sealed-secrets --controller-namespace kube-system < ./cluster-config/secrets/keycloak/admin-secret.local.yaml > infra-app-of-apps/keycloak/sealed-admin-secret.yaml
    ```