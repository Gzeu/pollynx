#!/bin/bash

# =================================================================
# Quality Audit Script pentru Proiectele GitHub Gzeu
# Analizează calitatea proiectului și oferă recomendări de îmbunătățire
# =================================================================

set -e

# Culori pentru output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Funcții helper
log_header() {
    echo -e "\n${BLUE}=== $1 ===${NC}"
}

log_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

log_error() {
    echo -e "${RED}✗ $1${NC}"
}

log_info() {
    echo -e "${PURPLE}ℹ $1${NC}"
}

# Obține numele repository-ului
REPO_NAME=$(basename "$(pwd)")

echo -e "${PURPLE}
┌─────────────────────────────────────────────────────────────┐
│                    🔍 QUALITY AUDIT REPORT                 │
│                     Repository: $REPO_NAME                    │
└─────────────────────────────────────────────────────────────┘${NC}\n"

# Inițializează scorurile
TOTAL_SCORE=0
MAX_SCORE=0
ISSUES_FOUND=()
RECOMMENDATIONS=()

# ============ ANALIZA STRUCTURII PROIECTULUI ============
log_header "📁 STRUCTURA PROIECTULUI"

if [ -f "README.md" ]; then
    readme_size=$(wc -c < "README.md" 2>/dev/null || echo 0)
    if [ "$readme_size" -gt 1000 ]; then
        log_success "README.md complet și detaliat (${readme_size} caractere)"
        TOTAL_SCORE=$((TOTAL_SCORE + 3))
    elif [ "$readme_size" -gt 300 ]; then
        log_warning "README.md există dar este scurt (${readme_size} caractere)"
        TOTAL_SCORE=$((TOTAL_SCORE + 1))
        RECOMMENDATIONS+=("Extinde README.md cu mai multe detalii, exemple de utilizare și documentație")
    else
        log_error "README.md prea scurt sau inexistent"
        ISSUES_FOUND+=("README.md lipsă sau incomplet")
        RECOMMENDATIONS+=("Creează un README.md complet cu descrierea proiectului, instrucțiuni de instalare și utilizare")
    fi
else
    log_error "README.md nu există"
    ISSUES_FOUND+=("README.md lipsă")
    RECOMMENDATIONS+=("Creează README.md")
fi
MAX_SCORE=$((MAX_SCORE + 3))

# Verifică LICENSE
if [ -f "LICENSE" ] || [ -f "LICENSE.md" ] || [ -f "LICENSE.txt" ]; then
    log_success "Licență prezentă"
    TOTAL_SCORE=$((TOTAL_SCORE + 2))
else
    log_warning "Licență lipsă"
    RECOMMENDATIONS+=("Adaugă un fișier LICENSE pentru clarificarea drepturilor de utilizare")
fi
MAX_SCORE=$((MAX_SCORE + 2))

# Verifică .gitignore
if [ -f ".gitignore" ]; then
    gitignore_lines=$(wc -l < ".gitignore" 2>/dev/null || echo 0)
    if [ "$gitignore_lines" -gt 10 ]; then
        log_success ".gitignore complet ($gitignore_lines linii)"
        TOTAL_SCORE=$((TOTAL_SCORE + 2))
    else
        log_warning ".gitignore există dar este simplu"
        TOTAL_SCORE=$((TOTAL_SCORE + 1))
    fi
else
    log_error ".gitignore lipsă"
    ISSUES_FOUND+=(".gitignore lipsă")
    RECOMMENDATIONS+=("Adaugă .gitignore pentru a evita commit-urile accidentale de fișiere temporare")
fi
MAX_SCORE=$((MAX_SCORE + 2))

# ============ ANALIZA CODULUI ============
log_header "💻 ANALIZA CODULUI"

# Calculează numărul total de linii de cod
if command -v find >/dev/null 2>&1; then
    # Exclude node_modules, .git, dist, build
    CODE_FILES=$(find . -type f \( -name "*.js" -o -name "*.ts" -o -name "*.jsx" -o -name "*.tsx" -o -name "*.py" -o -name "*.java" -o -name "*.cpp" -o -name "*.c" -o -name "*.cs" -o -name "*.go" -o -name "*.rs" -o -name "*.php" -o -name "*.rb" -o -name "*.swift" -o -name "*.kt" -o -name "*.scala" -o -name "*.dart" -o -name "*.sol" \) -not -path "./node_modules/*" -not -path "./.git/*" -not -path "./dist/*" -not -path "./build/*" -not -path "./target/*" 2>/dev/null)
    
    if [ -n "$CODE_FILES" ]; then
        TOTAL_LINES=$(echo "$CODE_FILES" | xargs wc -l 2>/dev/null | tail -1 | awk '{print $1}' || echo 0)
        FILE_COUNT=$(echo "$CODE_FILES" | wc -l)
        
        log_info "Fișiere de cod găsite: $FILE_COUNT"
        log_info "Total linii de cod: $TOTAL_LINES"
        
        if [ "$TOTAL_LINES" -gt 1000 ]; then
            log_success "Proiect substanțial ($TOTAL_LINES linii)"
            TOTAL_SCORE=$((TOTAL_SCORE + 3))
        elif [ "$TOTAL_LINES" -gt 100 ]; then
            log_warning "Proiect mic-mediu ($TOTAL_LINES linii)"
            TOTAL_SCORE=$((TOTAL_SCORE + 2))
        elif [ "$TOTAL_LINES" -gt 0 ]; then
            log_warning "Proiect foarte mic ($TOTAL_LINES linii)"
            TOTAL_SCORE=$((TOTAL_SCORE + 1))
            RECOMMENDATIONS+=("Dezvoltă mai mult codul - proiectul pare a fi în stadii incipiente")
        fi
        
        # Verifică diversitatea limbajelor
        LANGUAGES=$(echo "$CODE_FILES" | sed 's/.*\.//g' | sort | uniq | wc -l)
        if [ "$LANGUAGES" -gt 3 ]; then
            log_success "Diversitate de limbaje de programare ($LANGUAGES limbaje)"
            TOTAL_SCORE=$((TOTAL_SCORE + 1))
        fi
    else
        log_error "Nu s-au găsit fișiere de cod"
        ISSUES_FOUND+=("Lipsă fișiere de cod sursă")
        RECOMMENDATIONS+=("Adaugă cod sursă în repository - pare să fie doar documentație")
    fi
fi
MAX_SCORE=$((MAX_SCORE + 4))

# ============ CONFIGURĂRI ȘI DEPENDENȚE ============
log_header "⚙️ CONFIGURĂRI ȘI DEPENDENȚE"

# Verifică package.json (pentru proiecte Node.js)
if [ -f "package.json" ]; then
    log_success "package.json prezent"
    TOTAL_SCORE=$((TOTAL_SCORE + 2))
    
    # Verifică scripts în package.json
    if grep -q '"scripts"' package.json; then
        script_count=$(grep -A 10 '"scripts"' package.json | grep -c '":' || echo 0)
        if [ "$script_count" -gt 3 ]; then
            log_success "Scripts npm bine definite ($script_count scripts)"
            TOTAL_SCORE=$((TOTAL_SCORE + 1))
        fi
    fi
    
    # Verifică dependențe
    if grep -q '"dependencies"\|"devDependencies"' package.json; then
        log_success "Dependențe definite"
        TOTAL_SCORE=$((TOTAL_SCORE + 1))
    fi
fi

# Verifică requirements.txt (pentru proiecte Python)
if [ -f "requirements.txt" ]; then
    log_success "requirements.txt prezent"
    TOTAL_SCORE=$((TOTAL_SCORE + 2))
    req_count=$(wc -l < requirements.txt 2>/dev/null || echo 0)
    log_info "Dependențe Python: $req_count"
fi

# Verifică Cargo.toml (pentru proiecte Rust)
if [ -f "Cargo.toml" ]; then
    log_success "Cargo.toml prezent"
    TOTAL_SCORE=$((TOTAL_SCORE + 2))
fi

# Verifică pom.xml sau build.gradle (pentru proiecte Java)
if [ -f "pom.xml" ] || [ -f "build.gradle" ]; then
    log_success "Configurație build Java prezentă"
    TOTAL_SCORE=$((TOTAL_SCORE + 2))
fi

MAX_SCORE=$((MAX_SCORE + 8))

# ============ CI/CD ȘI DEPLOYMENT ============
log_header "🚀 CI/CD ȘI DEPLOYMENT"

# Verifică GitHub Actions
if [ -d ".github/workflows" ]; then
    workflow_count=$(find .github/workflows -name "*.yml" -o -name "*.yaml" | wc -l)
    if [ "$workflow_count" -gt 0 ]; then
        log_success "GitHub Actions configurate ($workflow_count workflows)"
        TOTAL_SCORE=$((TOTAL_SCORE + 3))
    fi
else
    log_warning "GitHub Actions lipsă"
    RECOMMENDATIONS+=("Configurează GitHub Actions pentru CI/CD automat")
fi

# Verifică Docker
if [ -f "Dockerfile" ]; then
    log_success "Dockerfile prezent"
    TOTAL_SCORE=$((TOTAL_SCORE + 2))
    if [ -f "docker-compose.yml" ] || [ -f "docker-compose.yaml" ]; then
        log_success "Docker Compose prezent"
        TOTAL_SCORE=$((TOTAL_SCORE + 1))
    fi
else
    log_warning "Docker configuration lipsă"
    RECOMMENDATIONS+=("Adaugă Dockerfile pentru containerizare")
fi

# Verifică alte configurări de deployment
DEPLOY_CONFIGS=("vercel.json" "netlify.toml" "render.yaml" "heroku.yml" ".platform.app.yaml")
for config in "${DEPLOY_CONFIGS[@]}"; do
    if [ -f "$config" ]; then
        log_success "Configurație deployment: $config"
        TOTAL_SCORE=$((TOTAL_SCORE + 1))
        break
    fi
done

MAX_SCORE=$((MAX_SCORE + 7))

# ============ TESTE ============
log_header "🧪 TESTE"

# Verifică directoare de teste
TEST_DIRS=("test" "tests" "__tests__" "spec" "cypress")
TEST_FOUND=false
for dir in "${TEST_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        test_files=$(find "$dir" -name "*.test.*" -o -name "*.spec.*" | wc -l)
        if [ "$test_files" -gt 0 ]; then
            log_success "Teste găsite în $dir ($test_files fișiere)"
            TOTAL_SCORE=$((TOTAL_SCORE + 3))
            TEST_FOUND=true
            break
        fi
    fi
done

if [ "$TEST_FOUND" = false ]; then
    # Caută fișiere de test în directorul curent
    test_files_root=$(find . -maxdepth 2 -name "*.test.*" -o -name "*.spec.*" | wc -l)
    if [ "$test_files_root" -gt 0 ]; then
        log_success "Teste găsite ($test_files_root fișiere)"
        TOTAL_SCORE=$((TOTAL_SCORE + 2))
    else
        log_error "Nu s-au găsit teste"
        ISSUES_FOUND+=("Lipsă teste unitare")
        RECOMMENDATIONS+=("Adaugă teste unitare pentru a îmbunătăți calitatea și fiabilitatea codului")
    fi
fi

MAX_SCORE=$((MAX_SCORE + 3))

# ============ DOCUMENTAȚIE ============
log_header "📚 DOCUMENTAȚIE"

# Verifică documentația
DOC_DIRS=("docs" "documentation" "doc")
DOC_FOUND=false
for dir in "${DOC_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        doc_files=$(find "$dir" -name "*.md" -o -name "*.rst" -o -name "*.txt" | wc -l)
        if [ "$doc_files" -gt 0 ]; then
            log_success "Documentație găsită în $dir ($doc_files fișiere)"
            TOTAL_SCORE=$((TOTAL_SCORE + 2))
            DOC_FOUND=true
            break
        fi
    fi
done

if [ "$DOC_FOUND" = false ]; then
    log_warning "Documentație suplimentară lipsă"
    RECOMMENDATIONS+=("Creează un director docs/ cu documentație detaliată")
fi

# Verifică comentarii în cod
if [ -n "$CODE_FILES" ]; then
    comment_lines=0
    for file in $CODE_FILES; do
        if [[ "$file" == *.py ]]; then
            comment_lines=$((comment_lines + $(grep -c "^[[:space:]]*#" "$file" 2>/dev/null || echo 0)))
        elif [[ "$file" == *.js ]] || [[ "$file" == *.ts ]]; then
            comment_lines=$((comment_lines + $(grep -c "^[[:space:]]*//" "$file" 2>/dev/null || echo 0)))
        fi
    done
    
    if [ "$comment_lines" -gt 20 ]; then
        log_success "Cod bine comentat ($comment_lines linii de comentarii)"
        TOTAL_SCORE=$((TOTAL_SCORE + 1))
    elif [ "$comment_lines" -gt 0 ]; then
        log_warning "Comentarii limitate în cod"
        RECOMMENDATIONS+=("Adaugă mai multe comentarii în cod pentru claritate")
    fi
fi

MAX_SCORE=$((MAX_SCORE + 3))

# ============ SECURITATE ============
log_header "🔒 SECURITATE"

# Verifică fișiere sensibile
SENSITIVE_FILES=(".env" "*.key" "*.pem" "config.json")
SENSITIVE_FOUND=false
for pattern in "${SENSITIVE_FILES[@]}"; do
    if ls $pattern 2>/dev/null; then
        log_error "Fișiere sensibile găsite: $pattern"
        ISSUES_FOUND+=("Fișiere sensibile în repository")
        SENSITIVE_FOUND=true
    fi
done

if [ "$SENSITIVE_FOUND" = false ]; then
    log_success "Nu s-au găsit fișiere sensibile în repository"
    TOTAL_SCORE=$((TOTAL_SCORE + 2))
fi

# Verifică .env.example
if [ -f ".env.example" ] || [ -f ".env.template" ]; then
    log_success "Template .env prezent"
    TOTAL_SCORE=$((TOTAL_SCORE + 1))
else
    if [ -f ".env" ]; then
        RECOMMENDATIONS+=("Creează .env.example și elimină .env din repository")
    fi
fi

MAX_SCORE=$((MAX_SCORE + 3))

# ============ CALCULARE SCOR FINAL ============
PERCENTAGE=$((TOTAL_SCORE * 100 / MAX_SCORE))

echo
log_header "📊 REZULTATE AUDIT"

echo -e "${BLUE}Scor total: ${TOTAL_SCORE}/${MAX_SCORE} (${PERCENTAGE}%)${NC}"

if [ $PERCENTAGE -ge 80 ]; then
    echo -e "${GREEN}🏆 EXCELENT - Proiect de înaltă calitate!${NC}"
elif [ $PERCENTAGE -ge 60 ]; then
    echo -e "${YELLOW}👍 BUN - Proiect decent cu îmbunătățiri posibile${NC}"
elif [ $PERCENTAGE -ge 40 ]; then
    echo -e "${YELLOW}⚠️ MEDIU - Necesită îmbunătățiri semnificative${NC}"
else
    echo -e "${RED}🚨 SLAB - Necesită atenție urgentă${NC}"
fi

# ============ PROBLEME GĂSITE ============
if [ ${#ISSUES_FOUND[@]} -gt 0 ]; then
    echo
    log_header "🚨 PROBLEME CRITICE GĂSITE"
    for issue in "${ISSUES_FOUND[@]}"; do
        log_error "$issue"
    done
fi

# ============ RECOMENDĂRI ============
if [ ${#RECOMMENDATIONS[@]} -gt 0 ]; then
    echo
    log_header "💡 RECOMANDĂRI PENTRU ÎMBUNĂTĂȚIRE"
    for i in "${!RECOMMENDATIONS[@]}"; do
        echo -e "${YELLOW}$((i+1)). ${RECOMMENDATIONS[i]}${NC}"
    done
fi

# ============ RECOMANDĂRI SPECIFICE PENTRU PROIECTE SLABE ============
if [ $PERCENTAGE -lt 40 ]; then
    echo
    log_header "🔧 PLAN DE ACȚIUNE PENTRU ÎMBUNĂTĂȚIRE"
    
    echo -e "${PURPLE}Prioritate ÎNALTĂ:${NC}"
    echo -e "  1. Creează un README.md complet cu descrierea proiectului"
    echo -e "  2. Adaugă licență (MIT, Apache 2.0, etc.)"
    echo -e "  3. Configurează .gitignore corespunzător"
    echo -e "  4. Adaugă cod sursă dacă lipsește"
    
    echo -e "\n${PURPLE}Prioritate MEDIE:${NC}"
    echo -e "  1. Configurează GitHub Actions pentru CI/CD"
    echo -e "  2. Adaugă teste unitare"
    echo -e "  3. Creează documentație în docs/"
    echo -e "  4. Adaugă Dockerfile pentru containerizare"
    
    echo -e "\n${PURPLE}Prioritate SCĂZUTĂ:${NC}"
    echo -e "  1. Îmbunătățește comentariile în cod"
    echo -e "  2. Adaugă badges în README"
    echo -e "  3. Configurează deployment automat"
    echo -e "  4. Adaugă contributing guidelines"
fi

# ============ RAPORT JSON ============
REPORT_FILE="quality-audit-report.json"
cat > "$REPORT_FILE" << EOF
{
  "repository": "$REPO_NAME",
  "audit_date": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "score": {
    "total": $TOTAL_SCORE,
    "maximum": $MAX_SCORE,
    "percentage": $PERCENTAGE
  },
  "issues_count": ${#ISSUES_FOUND[@]},
  "recommendations_count": ${#RECOMMENDATIONS[@]},
  "files_analyzed": {
    "code_files": $(echo "$CODE_FILES" | wc -l 2>/dev/null || echo 0),
    "total_lines": ${TOTAL_LINES:-0}
  },
  "quality_level": "$(if [ $PERCENTAGE -ge 80 ]; then echo 'excellent'; elif [ $PERCENTAGE -ge 60 ]; then echo 'good'; elif [ $PERCENTAGE -ge 40 ]; then echo 'medium'; else echo 'poor'; fi)"
}
EOF

echo
log_info "Raport detaliat salvat în: $REPORT_FILE"

echo -e "\n${PURPLE}┌─────────────────────────────────────────────────────────────┐
│                   🏁 AUDIT FINALIZAT                       │
│          Pentru suport: https://github.com/Gzeu            │
└─────────────────────────────────────────────────────────────┘${NC}\n"

# Exit cu cod corespunzător calității
if [ $PERCENTAGE -ge 60 ]; then
    exit 0
else
    exit 1
fi