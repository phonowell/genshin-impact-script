# GIS 原生宿主

[强制安全规范](../docs/native-safety.md) · [架构规范与 C ABI](../docs/native-plugin-spec.md) · [Windows 快速使用](USAGE.md) · [常驻接口](live.h) · [窗口定位接口](plugin.h)

仅面向 Windows 10/11 x64。使用 CMake 3.28+ 和 Windows C++20 工具链。以下命令在 native 目录使用 Visual Studio 生成器，默认测试另需 C 编译器。

```sh
cmake -S . -B dist/native -A x64
cmake --build dist/native --config Release
ctest --test-dir dist/native -C Release --output-on-failure
cmake --install dist/native --config Release --prefix dist/package
```

默认 Release 优先优化体积。配置时传入 `-DGIS_SMALL=OFF` 可关闭体积优化，`-DBUILD_TESTING=OFF` 可跳过测试模块。安装包中 include 仅供插件开发使用。

**当前禁止面向玩家发布。** 仅在隔离测试桌面使用，见[观察与窗口定位说明](USAGE.md)。`--run` 返回 6，当前构建没有自动键鼠输入路径。观察和定位共用插件信任检查。

四个官方 DLL 构建完成后，由 pin.cmake 生成各配置独立的 SHA-256 摘要并编入宿主。禁止在生成摘要后单独重签、压缩或替换 DLL。测试程序单独链接模拟权限检查，验收宿主的真实权限分支需另以普通及提升权限验证。不得把 live_test.exe 或 external.dll 放进分发包。

## 发布构建

使用 LLVM-MinGW UCRT 时，指定 Windows x64 工具链和单配置生成器。交叉编译只生成 Windows EXE 和 DLL。测试需要 Windows 环境或单独配置的兼容层。

```sh
cmake -S . -B dist/win -G Ninja -DCMAKE_SYSTEM_NAME=Windows -DCMAKE_CXX_COMPILER=x86_64-w64-mingw32-clang++ -DCMAKE_C_COMPILER=x86_64-w64-mingw32-clang -DCMAKE_BUILD_TYPE=Release
cmake --build dist/win
cmake --install dist/win --prefix dist/win64
```

发布包只取全新安装目录。检测到 llvm-readobj 时，默认构建会执行 audit_imports；缺工具须补做导入审查。使用 llvm-objdump -p 或 dumpbin /dependents 逐个核验宿主和官方 DLL 的导入表。LLVM-MinGW 版本使用系统 UCRT，关闭 C++ 标准库自动链接。MSVC 配置使用静态 CRT。测试程序可单独使用 C++ 运行库，不随包发布。

## 可选的 Windows x64 基准

使用 Visual Studio C++ 工具链、Python 3、psutil、Ahk2Exe 和 AHK v2 64 位解释器。按安装路径调整以下命令。

```powershell
python -m pip install psutil
.\benchmark-windows.ps1 -Compiler "C:\Program Files\AutoHotkey\Compiler\Ahk2Exe.exe" -Base "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"
```

脚本使用 `-DGIS_BENCHMARK=ON` 构建常规和体积优化两种原生 Release，执行 CTest，再与无壳 AHK v2 空脚本比较。该选项只在基准构建中启用 `--bench-idle`，并阻止安装基准包。常规构建默认关闭此选项。各组随机交替，预热 3 次、测量 30 次。从创建进程前计时到收到 ready，50 ms 后采样工作集，随后终止样本。此空闲基线不包含插件加载和游戏运行。
