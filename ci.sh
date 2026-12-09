#!/usr/bin/env bash
set -e

lint() {
    echo "Menjalankan linting..."
    [[ -d .venv ]] || python3 -m venv .venv
    .venv/bin/pip install -q -r requirements.txt -r requirements-dev.txt
    .venv/bin/flake8 src tests
}

test_unit() {
    rm -f laporan-test.xml
    [[ -d .venv ]] || python3 -m venv .venv || return 1
    .venv/bin/pip install -q -r requirements.txt \
      -r requirements-dev.txt || return 1
    .venv/bin/python -m pytest -q --junitxml=laporan-test.xml tests \
      || return 1
}

test() {
    test_unit
}

build_image() {
    echo "Membangun container image..."
    TAG="sentra:$(git rev-parse --short HEAD)"
    docker build -t "$TAG" .
    docker tag "$TAG" sentra:main
}

smoke_test() {
    echo "Menjalankan smoke test..."
    TAG="sentra:$(git rev-parse --short HEAD)"
    docker run -d --name sentra-app -p 5000:5000 "$TAG"
    sleep 3
    curl -fsS http://127.0.0.1:5000/health || (docker logs sentra-app && docker rm -f sentra-app && exit 1)
    docker rm -f sentra-app
}

case "$1" in
    lint) lint ;;
    test) test_unit ;;
    build) build_image ;;
    smoke) smoke_test ;;
    *)
        echo "Penggunaan: $0 {lint|test|build|smoke}"
        exit 1
        ;;
esac
