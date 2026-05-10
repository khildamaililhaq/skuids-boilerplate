#!/bin/bash

# Ensure script stops on errors
set -e

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <old_name> <new_name>"
    echo "Example: $0 Boilerplate MyAwesomeApp"
    exit 1
fi

OLD_NAME=$1
NEW_NAME=$2

echo "Searching and replacing '$OLD_NAME' with '$NEW_NAME' in file contents..."

# Find all files excluding .git, log, tmp, coverage directories, and this script
# and replace the occurrences.
find . -type f \
    -not -path "*/\.git/*" \
    -not -path "*/log/*" \
    -not -path "*/tmp/*" \
    -not -path "*/coverage/*" \
    -not -name "$(basename "$0")" \
    -exec grep -Il "$OLD_NAME" {} + | xargs -r sed -i "s/$OLD_NAME/$NEW_NAME/g"

echo "Content replacement finished!"

echo "Reinitializing git repository..."
rm -rf .git
git init
git add .
git commit -m "Rename project from $OLD_NAME to $NEW_NAME"

echo ""
echo "Note: If your project uses different casing conventions (e.g., PascalCase vs snake_case),"
echo "you may want to run this script again for the other cases."
echo "For example, if you just ran:"
echo "  $0 Boilerplate MyApp"
echo "You might also want to run:"
echo "  $0 boilerplate my_app"
