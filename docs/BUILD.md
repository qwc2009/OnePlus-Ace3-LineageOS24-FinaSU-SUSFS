# Build design

The build will fetch pinned sources into `work/` and keep them out of the project repository. Pending reproducible pins: Clang r450784e distribution commit, manager certificate size/SHA-256, and any device packaging inputs.

Build flow: fetch locked sources -> integrate FinaSU Built-In -> apply SUSFS candidate -> merge LineageOS fragments and project config -> generate UAPI headers -> compile -> static artifact checks -> package AnyKernel3.

No build has been completed yet.
