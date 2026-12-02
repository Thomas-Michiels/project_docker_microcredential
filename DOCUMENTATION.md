# Project Docker microcredential

Thomas Michiels - micro-credential VIB/UGent, Reproducible data analysis

- GitHub: https://github.com/Thomas-Michiels/project_docker_microcredential
- Docker Hub: https://hub.docker.com/r/thomasmichi/iris-train and https://hub.docker.com/r/thomasmichi/iris-infer

## 1. Training the model with Docker

First, I completed the `Dockerfile.train`. It starts from `python:3.9-slim`, it installs the requirements, copies `train.py` and runs it. I start the script with the absolute path `/app/train.py`

I work on an Apple Silicon Mac (arm64), but the HPC nodes are amd64. So I built the image for both platforms with `docker buildx` and pushed it to Docker Hub in the same step:

```bash
docker login -u thomasmichi
docker buildx build --platform linux/amd64,linux/arm64 -f Dockerfile.train -t thomasmichi/iris-train:1.0 --push .
```

I ran the training with a named volume, so the model is kept after the container stops and the inference container can use it:

```bash
docker volume create iris_models
docker run --rm -v iris_models:/app/models thomasmichi/iris-train:1.0
```

Output: `Model training complete and saved as iris_model.pkl`

## 2. Running the model with Docker

The instructions in `Dockerfile.infer` were in the wrong order. `FROM` has to be the first instruction, `WORKDIR` has to come before the `COPY` steps, the requirements are installed before `server.py` is copied and `CMD` is last.

```bash
docker buildx build --platform linux/amd64,linux/arm64 -f Dockerfile.infer -t thomasmichi/iris-infer:1.0 --push .
docker run -d --name iris-server -p 8080:8080 -v iris_models:/app/models thomasmichi/iris-infer:1.0
```

## 3. Docker Hub

Both images are on my Docker Hub account `thomasmichi`. `docker buildx imagetools inspect thomasmichi/iris-train:1.0` shows a `linux/amd64` and a `linux/arm64` version

## 4. Apptainer image on HPC-UGent

I used Apptainer to convert the Docker Hub image into a `.sif` image. `build_apptainer.sh` is a Slurm job script that:

1. sets the Apptainer cache and temp folders to `/tmp` on the compute node, to keep them out of my home folder for storage capacity reasons
2. builds `iris-train_1.0.sif` from `docker://thomasmichi/iris-train:1.0` on my VO scratch folder
3. runs the training with `apptainer run`
4. loads the model inside the container and predicts two flowers as a check

```bash
git clone https://github.com/Thomas-Michiels/project_docker_microcredential.git
cd project_docker_microcredential
mkdir -p logs
sbatch build_apptainer.sh
```

Result (the logs are in `logs/`): the build finished (119 MB `.sif`), the training ran inside the container and saved `iris_model.pkl`, and the test predictions were `setosa` for [5.1, 3.5, 1.4, 0.2] and `virginica` for [6.7, 3.0, 5.2, 2.3].

