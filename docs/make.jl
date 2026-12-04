using Documenter
using Unitful
using UnitToggler


DocMeta.setdocmeta!(UnitToggler, :DocTestSetup, :(using UnitToggler, Unitful); recursive = true)


makedocs(;
	sitename = "UnitToggler.jl",
	format = Documenter.HTML(prettyurls = get(ENV, "CI", nothing) == "true"),
	modules = [UnitToggler],
	pages = [
		"Home" => "index.md",
		"Unit toggler" => "unitToggler.md",
		"API" => "api.md",
	]
)

deploydocs(;
	repo = "github.com/rafaelab/UnitToggler.jl.git",
	branch = "gh-pages",
	devbranch = "main",
	push_preview = false,
	versions = nothing
)
