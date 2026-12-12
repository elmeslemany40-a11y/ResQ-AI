args <- commandArgs(trailingOnly=TRUE)
if(length(args)!=2) stop('Usage: Rscript bridge_forecast.R YYYY-MM-DD Night|Morning|Evening')
source('R/common/setup.R',encoding='UTF-8'); source('R/common/features.R',encoding='UTF-8'); source('R/common/models.R',encoding='UTF-8')
keras <- load_keras(); date0 <- as.Date(args[1]); shift0 <- args[2]; no <- match(shift0,SHIFTS); stopifnot(!is.na(no))
s <- readRDS('data/processed/shift_series.rds'); s <- s[date<date0 | (date==date0 & match(shift,SHIFTS)<no), .(borough,date,shift,calls)]
full <- rbind(s,data.table(borough=BOROUGHS,date=date0,shift=shift0,calls=NA_integer_)); b <- readRDS('outputs/models/forecast_bundle.rds'); seqs <- sequence_array(full,b$scaler,CFG$seq_len)
idx <- match(paste(BOROUGHS,date0,shift0),paste(seqs$meta$borough,seqs$meta$date,seqs$meta$shift)); stopifnot(!anyNA(idx)); i <- match(BOROUGHS,b$scaler$borough)
p <- keras$models$load_model('outputs/models/LSTM.keras',compile=FALSE)$predict(seqs$x[idx,,,drop=FALSE],verbose=0L)
cat(jsonlite::toJSON(data.frame(borough=BOROUGHS, forecast_calls=pmax(0,as.numeric(p)*b$scaler$sigma[i]+b$scaler$mu[i])),dataframe='rows',auto_unbox=TRUE,digits=12))
