# Build s2.cpp (Fish Audio S2-Pro GGML engine) with CUDA for the RTX 3060 (sm_86)
FROM nvidia/cuda:12.8.1-devel-ubuntu24.04 AS build
RUN apt-get update && apt-get install -y --no-install-recommends cmake g++ git && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY src/ .
# Local speed-ups for this machine (see patches/)
COPY patches/ /patches/
RUN for p in /patches/*.patch; do git apply "$p"; done
RUN cmake -B build -DCMAKE_BUILD_TYPE=Release -DS2_CUDA=ON -DCMAKE_CUDA_ARCHITECTURES=86 \
      -DCMAKE_EXE_LINKER_FLAGS="-Wl,--allow-shlib-undefined" \
 && cmake --build build --parallel $(nproc) \
 && mkdir /out && find build -name '*.so*' -exec cp -P {} /out/ \;

FROM nvidia/cuda:12.8.1-runtime-ubuntu24.04
RUN apt-get update && apt-get install -y --no-install-recommends libgomp1 && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/build/s2 /usr/local/bin/s2
COPY --from=build /out/ /usr/local/lib/
RUN ldconfig
WORKDIR /models
EXPOSE 3030
ENTRYPOINT ["s2"]
CMD ["--model", "/models/s2-pro-q8_0.gguf", "--tokenizer", "/models/tokenizer.json", "--cuda", "0", "--server", "--host", "0.0.0.0", "--port", "3030"]
