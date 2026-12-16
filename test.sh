#!/usr/bin/env bash
# Shows which version (BLUE/GREEN) active and preview return.
export PATH=$PATH:/var/lib/rancher/rke2/bin
NS=demo-bluegreen
kubectl -n $NS delete pod curl-test --ignore-not-found >/dev/null 2>&1
kubectl -n $NS run curl-test --image=curlimages/curl --restart=Never --command -- sleep 300 >/dev/null
kubectl -n $NS wait --for=condition=Ready pod/curl-test --timeout=60s >/dev/null
echo -n "active  : "; kubectl -n $NS exec curl-test -- curl -s http://nginx-active  | grep -o '<h1>.*</h1>'
echo -n "preview : "; kubectl -n $NS exec curl-test -- curl -s http://nginx-preview | grep -o '<h1>.*</h1>'
kubectl -n $NS delete pod curl-test --now >/dev/null 2>&1
