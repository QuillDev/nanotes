// Builds the browser app into dist-web-blood, laid out the way the sync server serves dist-web.
// It serves only .js and .css, so the program, fonts and shaders travel inside a script.
import { $ } from "bun";
import { mkdir, rm } from "node:fs/promises";
import { join } from "node:path";

const blood = join(import.meta.dir, ".."), made = join(blood, "build/web"), out = join(blood, "../dist-web-blood");
const tool = process.env["BLOOD"] ?? `${process.env["HOME"]}/.blood/toolchains/v0.0.24/blood`;
await rm(made, { recursive: true, force: true });
await mkdir(made, { recursive: true });
await $`${tool} build nanotes.web --target wasm32-unknown-unknown --emit cdylib -o build/web/app.wasm`.cwd(blood);
await $`sh nako-native/scripts/copy-web-host.sh build/web`.cwd(blood);

const data = async (path: string, type: string) => `data:${type};base64,${Buffer.from(await Bun.file(path).arrayBuffer()).toString("base64")}`;
const fonts: Record<string, string> = {};
for (const name of ["Inter-Regular", "Inter-Medium", "Inter-SemiBold", "Inter-MediumItalic"]) fonts[name] = await data(join(blood, `desktop/fonts/${name}.ttf`), "font/ttf");
const assets = `export const app = ${JSON.stringify(await data(join(made, "app.wasm"), "application/wasm"))}, fonts = ${JSON.stringify(fonts)}`;
const shaders = JSON.stringify(await data(join(made, "shaders.wgsl"), "text/plain"));

const built = await Bun.build({
  entrypoints: [join(import.meta.dir, "js/app.js")],
  target: "browser",
  minify: true,
  splitting: true,
  naming: { entry: "web-app.js", chunk: "[name]-[hash].js" },
  publicPath: "/assets/",
  plugins: [{
    name: "assets",
    setup(build) {
      build.onResolve({ filter: /^nanotes:assets$/ }, () => ({ path: "assets", namespace: "nanotes" }));
      build.onLoad({ filter: /.*/, namespace: "nanotes" }, () => ({ contents: assets, loader: "js" }));
      build.onLoad({ filter: /build\/web\/renderer\.js$/ }, async ({ path }) => {
        const text = await Bun.file(path).text(), from = "new URL(name, import.meta.url)";
        if (!text.includes(from)) throw Error("renderer.js no longer loads shaders.wgsl the way this build expects");
        return { contents: text.replace(from, `({ "shaders.wgsl": ${shaders} })[name]`), loader: "js" };
      });
    },
  }],
});
await rm(out, { recursive: true, force: true });
for (const file of built.outputs) await Bun.write(join(out, file.path), file);
await Bun.write(join(out, "web-app.css"), Bun.file(join(import.meta.dir, "js/app.css")));
