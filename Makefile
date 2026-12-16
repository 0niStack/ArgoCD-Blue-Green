# Usage: make app REPO=https://github.com/<you>/argocd-rollouts-bluegreen.git
REPO ?=
NS   ?= demo-bluegreen

.PHONY: prepare install app watch test promote undo argocd-ui argocd-password rollouts-ui refresh clean

prepare:
	./01-install/prepare.sh

install:
	./01-install/install.sh

app:
	@test -n "$(REPO)" || (echo "Set REPO=https://github.com/<you>/<repo>.git" && exit 1)
	sed 's#REPO_URL_PLACEHOLDER#$(REPO)#' argocd/application.yaml | kubectl apply -f -

watch:
	kubectl argo rollouts get rollout nginx -n $(NS) --watch

test:
	./test.sh

promote:
	kubectl argo rollouts promote nginx -n $(NS)

undo:
	kubectl argo rollouts undo nginx -n $(NS)

# Don't wait for Argo CD's 3 min polling
refresh:
	kubectl -n argocd annotate application nginx-bluegreen argocd.argoproj.io/refresh=hard --overwrite

argocd-password:
	@kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo

argocd-ui:
	kubectl -n argocd port-forward --address 0.0.0.0 svc/argocd-server 8080:80

rollouts-ui:
	kubectl -n argo-rollouts port-forward --address 0.0.0.0 svc/argo-rollouts-dashboard 3100:3100

clean:
	-kubectl -n argocd delete application nginx-bluegreen
	-helm uninstall argo-rollouts -n argo-rollouts
	-helm uninstall argocd -n argocd
	-kubectl delete ns argo-rollouts argocd $(NS)
