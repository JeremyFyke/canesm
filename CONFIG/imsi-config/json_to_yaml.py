from pathlib import Path
import json5
import yaml


def convert_json_to_yaml(source_dir, target_dir):
    """
    Recursively converts JSON files in a directory to YAML files and replicates
    the directory structure in the target directory.

    Args:
        source_dir (str): Path to the source directory containing JSON files.
        target_dir (str): Path to the target directory to save YAML files.
    """
    source_path = Path(source_dir)
    target_path = Path(target_dir)

    # Ensure the target directory exists
    for source_subpath in source_path.rglob("*"):
        if source_subpath.suffix in [".json", ".jsonc"]:
            # Compute the relative path and corresponding target path
            relative_path = source_subpath.relative_to(source_path)
            target_subdir = target_path / relative_path.parent
            # target_subdir.mkdir(parents=True, exist_ok=True)

            # Construct the target file path
            target_file = target_subdir / source_subpath.with_suffix(".yaml").name

            # Convert JSON to YAML
            with source_subpath.open("r") as json_file:
                data = json5.load(json_file)
                with target_file.open("w") as yaml_file:
                    yaml.dump(data, yaml_file, default_flow_style=False, sort_keys=False)
                print(f"Converted: {source_subpath} -> {target_file}")


def add_shell_wrapping_to_dollar_strings(source_dir, target_dir):
    """Adds leading  escape character to shell variables so they can be
    interpretted by OmegaConf
    """
    source_path = Path(source_dir)
    target_path = Path(target_dir)
    for source_subpath in target_path.rglob("*.yaml"):
        # go through each key and value and wrap any string containing $ with "\${original_value}"}
        with source_subpath.open("r") as yaml_file:
            data = yaml.safe_load(yaml_file)

        def wrap_dollar_signs(obj):
            if isinstance(obj, dict):
                return {k: wrap_dollar_signs(v) for k, v in obj.items()}
            elif isinstance(obj, list):
                return [wrap_dollar_signs(i) for i in obj]
            elif isinstance(obj, str) and "${" in obj:
                # find the location of '$' in obj and convert it to '\$'
                obj = obj.replace("${", r"\${")
                return obj
            else:
                return obj

        updated_data = wrap_dollar_signs(data)

        target_file = target_path / source_subpath.relative_to(source_path)
        target_file.parent.mkdir(parents=True, exist_ok=True)

        with target_file.open("w") as yaml_file:
            yaml.dump(updated_data, yaml_file, default_flow_style=False, sort_keys=False)

        print(f"Updated: {source_subpath} -> {target_file}")


if __name__ == "__main__":
    # Define source and target directories
    source_directory = (
        "/home/rna001/DEVELOPMENT/config_refactor/fix_update/imsi-integration/CanESM5/CONFIG/imsi-config/"
    )
    # Replace with your source directory
    target_directory = (
        "/home/rna001/DEVELOPMENT/config_refactor/fix_update/new_yamls/"
    )

    convert_json_to_yaml(source_directory, target_directory)
    add_shell_wrapping_to_dollar_strings(target_directory, target_directory)
