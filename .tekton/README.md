# OpenShift lab and Coursera evidence

Run these commands in the IBM Skills Network OpenShift lab terminal with your assigned project selected. The pipeline uses the OpenShift Pipelines Operator's `buildah` task from the `openshift-pipelines` namespace and the project's `pipeline` service account. That service account needs permission to push to the integrated registry and manage the app's Deployment, Service, and Route.

## Publish the project to GitHub

On the [IBM JavaScript starter](https://github.com/ibm-developer-skills-network/hdjqg-ci-cd-final-project-template), choose **Use this template** → **Create a new repository**. Name it `ci-cd-final-project` and choose **Public**. If you already created the course repository, use that repository.

Clone your repository. In the clone, extract the contents of the ZIP's `ci-cd-final-project/` folder, including `.github/` and `.tekton/`. Keep the clone's `.git/` directory. Then run:

```bash
git add -A
git diff --cached --stat
git commit -m "Implement GitHub Actions and OpenShift pipelines"
git push origin main
```

## Start a pipeline run

Push the files to your public course repository first so Coursera can open the submitted file URLs and Tekton can clone the source. Substitute the repository URL below and use a pushed commit SHA if you want to run a specific revision.

```bash
repo_url='https://github.com/YOUR-USER/ci-cd-final-project.git'
revision=main
project="$(oc project -q)"

oc apply -f .tekton/tasks.yml -f .tekton/pipeline.yml -f .tekton/pvc.yml
oc create imagestream counter-service --dry-run=client -o yaml | oc apply -f -

run="$(oc create -f - -o jsonpath='{.metadata.name}' <<YAML
apiVersion: tekton.dev/v1
kind: PipelineRun
metadata:
  generateName: oc-pipelines-oc-final-
spec:
  pipelineRef:
    name: oc-pipelines-oc-final
  taskRunTemplate:
    serviceAccountName: pipeline
  params:
    - name: source-url
      value: "${repo_url}"
    - name: source-revision
      value: "${revision}"
    - name: image
      value: "image-registry.openshift-image-registry.svc:5000/${project}/counter-service:latest"
  workspaces:
    - name: output
      persistentVolumeClaim:
        claimName: oc-lab-pvc
YAML
)"
printf 'PipelineRun: %s\n' "$run"
oc wait --for=condition=Succeeded "pipelinerun/$run" --timeout=20m
```

If the lab exposes Buildah only as the legacy `ClusterTask` (check `oc get clustertask buildah`), use `apiVersion: tekton.dev/v1beta1` for the Pipeline and replace the Buildah task's resolver block with `taskRef: {name: buildah, kind: ClusterTask}`. Keep the workspace and image inputs unchanged.

Start one run at a time because runs reuse the same PVC and checkout directory. Some storage classes bind the PVC only when a pod first uses it. If a run stops, use `oc describe "pipelinerun/$run"` and inspect the failed task in the OpenShift console.

## Collect the eight grading items

| Question | What to submit |
| --- | --- |
| 1 | Public GitHub file URL for `README.md`. |
| 2 | Public GitHub file URL for `.github/workflows/workflow.yml`, showing **Lint with ESLint** and **Run unit tests with Jest**. |
| 3 | Public GitHub file URL for `.tekton/tasks.yml`, showing the `cleanup` and `jest-test` tasks. |
| 4 | Paste the contents of `cicd-github-validate.txt` from the successful GitHub Actions run for the submitted commit. |
| 5 | Upload `oc-pipelines-console-pvc-details.png` showing the PVC details with storage class `skills-network-learner` and requested capacity of 1 GiB (the lab’s 1 GB setting). |
| 6 | Upload `oc-pipelines-oc-final.png` showing the Pipeline definition and all six tasks. |
| 7 | Upload `oc-pipelines-oc-green.png` showing the PipelineRun with status **Succeeded** and all six tasks. |
| 8 | Paste the contents of `oc-pipeline-application-logs.txt`, including `SERVICERUNNING` and port 8000. |

For questions 1–3, open each file in your public GitHub repository and copy its full file URL. For questions 6–7, the task graph should show `cleanup`, `git-clone`, `eslint`, `jest-test`, `buildah`, and `deploy`.

For question 4, run these commands from an authenticated GitHub CLI session in your repository. Replace `RUN_ID` with the successful run for the commit you are submitting.

```bash
gh run list --workflow workflow.yml
gh run view RUN_ID > cicd-github-validate.txt
gh run view RUN_ID --log >> cicd-github-validate.txt
```

For question 8, make a request to the route in your lab and capture the Deployment logs.

```bash
host="$(oc get route counter-service -o jsonpath='{.spec.host}')"
curl -fsS "https://${host}/health"
curl -fsS "https://${host}/counters"
oc logs deployment/counter-service --timestamps | tee oc-pipeline-application-logs.txt
```
