#!/bin/sh

docker login
#docker buildx bake --progress=plain --jobs=2
docker buildx bake --jobs=2 --push