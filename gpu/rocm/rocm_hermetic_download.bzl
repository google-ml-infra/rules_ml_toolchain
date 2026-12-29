"""Repository rule that provides a ROCm distribution, local or downloaded."""

_DISTRIBUTION_PATH = "rocm_dist"

_ROCM_PATH = "ROCM_PATH"
_ROCM_DISTRO_URL = "ROCM_DISTRO_URL"
_ROCM_DISTRO_HASH = "ROCM_DISTRO_HASH"

# Value of ROCM_DISTRO_HASH that disables the verification of the tarball
_NO_HASH = "no_hash"

# Used when neither the environment variables nor the attributes are set
_DEFAULT_ROCM_DISTRO_URL = "https://stable.repo.amd.com/rocm/core/tarball/therock-dist-linux-multiarch-10.2.0.tar.gz"
_DEFAULT_ROCM_DISTRO_HASH = "6ac0b54de1a410b9727c37607c4c2cb6b4795c3db0a9b01393bccc8d8d01e87b"

def _tpl_path(repository_ctx, labelname):
    """Returns the path to a template file."""
    return repository_ctx.path(Label("//gpu/rocm:{}".format(labelname)))

def _get_file_name(url):
    """Extracts filename from URL."""
    last_slash_index = url.rfind("/")
    return url[last_slash_index + 1:]

def _rocm_hermetic_download_impl(repository_ctx):
    """Symlinks a local ROCm or downloads and extracts a ROCm tarball."""
    rocm_path = repository_ctx.getenv(_ROCM_PATH, "")
    if bool(repository_ctx.attr.url) != bool(repository_ctx.attr.sha256):
        fail("The url and sha256 attributes must be set together.")
    url = repository_ctx.getenv(_ROCM_DISTRO_URL, repository_ctx.attr.url or _DEFAULT_ROCM_DISTRO_URL)
    sha256 = repository_ctx.getenv(_ROCM_DISTRO_HASH, repository_ctx.attr.sha256 or _DEFAULT_ROCM_DISTRO_HASH)
    if sha256 == _NO_HASH:
        sha256 = ""

    repository_ctx.file(".index")

    if rocm_path:
        repository_ctx.symlink(rocm_path, _DISTRIBUTION_PATH)
    else:
        file_name = _get_file_name(url)
        print("Downloading {}".format(url))
        repository_ctx.report_progress("Downloading and extracting {}, expected hash is {}".format(url, sha256 or _NO_HASH))

        repository_ctx.download_and_extract(
            url = url,
            output = _DISTRIBUTION_PATH,
            sha256 = sha256,
        )

        repository_ctx.delete(file_name)

    # Create BUILD file from template
    repository_ctx.template(
        "BUILD",
        _tpl_path(repository_ctx, "rocm_dist.BUILD.tpl"),
        {
            "%{rocm_root}": _DISTRIBUTION_PATH,
        },
    )

    # The tree is fixed by url and sha256, which lets --repo_contents_cache
    # share it across workspaces. Without a hash the content is not known.
    if not rocm_path and sha256 and hasattr(repository_ctx, "repo_metadata"):
        return repository_ctx.repo_metadata(reproducible = True)
    return None

rocm_hermetic_download = repository_rule(
    implementation = _rocm_hermetic_download_impl,
    attrs = {
        "url": attr.string(
            doc = "URL of the ROCm distribution tarball, used if ROCM_DISTRO_URL is not set.",
        ),
        "sha256": attr.string(
            doc = "SHA256 hash of the tarball or \"no_hash\", used if ROCM_DISTRO_HASH is not set.",
        ),
    },
    doc = """Provides a ROCm distribution, configured through environment variables:

  * `ROCM_PATH`: Local ROCm installation to use instead of downloading one.
  * `ROCM_DISTRO_URL`: URL of the ROCm distribution tarball to download.
  * `ROCM_DISTRO_HASH`: SHA256 hash of the ROCm distribution tarball, or "no_hash"
    to skip its verification.

`ROCM_DISTRO_URL` and `ROCM_DISTRO_HASH` default to the `url` and `sha256`
attributes, and to a multiarch distribution if the attributes are not set.
""",
)
